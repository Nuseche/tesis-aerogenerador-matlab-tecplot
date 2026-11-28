function report=compare_rotor_modes(folder,rpmStep)
%COMPARE_ROTOR_MODES Complete turbine: 0 versus 12 rpm, local homologous MBC.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
if nargin<1,folder=fullfile(root,'runs','spin_modes_20261128');end
if ~isfolder(folder),mkdir(folder);end
if nargin<2,rpmStep=.25;end
cfg=config_aeroelastic_snl100();cfg.gravity.enabled=false;
cfg.damping.alpha=0;cfg.damping.beta=0;cfg.rotor.rampSeconds=0;
cfg.rotor.azimuthRad=0;cfg.aeroelastic.saveResults=false;
cfg.aerodynamics.windVelocity=[0 0 0];
md=model.build_model(io.load_model_data(cfg),cfg);s=aero.prepare_structure(md,cfg);
o0=aero.turbine_mbc_operators(s,0,0);M=o0.M;n=12;nc=30;
zero=modal.solve_conservative_modes(M,o0.K,struct('number',nc,'tolerance',1e-12));
V0=zero.modes(:,1:n);V=V0;Phi0=o0.recovery*V0;
rpm=(0:rpmStep:12).';lambda=zeros(n,numel(rpm));lambda(:,1)=1i*zero.omegaRadPerSec(1:n);
trackingMAC=ones(n,numel(rpm));trackedIndex=repmat((1:n).',1,numel(rpm));
actionResidual=zeros(n,numel(rpm));
for k=2:numel(rpm)
    op=aero.turbine_mbc_operators(s,0,rpm(k)*pi/30);
    r=modal.solve_quadratic_modes(op.M,op.D,op.K,struct('number',nc,'tolerance',1e-12,'maxIterations',2500));
    assert(all(imag(r.eigenvalues)>0));
    mac=modal.modal_assurance_criterion(V,r.modes,M);
    assignment=modal.optimal_assignment(mac);
    W=r.modes(:,assignment);
    for j=1:n
        phase=angle(V(:,j)'*M*W(:,j));W(:,j)=W(:,j)*exp(-1i*phase);
        trackingMAC(j,k)=mac(j,assignment(j));
        v=W(:,j);l=r.eigenvalues(assignment(j));
        actionResidual(j,k)=norm(l*l*op.M*v+l*op.D*v+op.K*v)/ ...
            (abs(l*l)*norm(op.M*v)+abs(l)*norm(op.D*v)+norm(op.K*v));
    end
    V=W;lambda(:,k)=r.eigenvalues(assignment);trackedIndex(:,k)=assignment;
    fprintf('rpm=%g min step MAC %.6g max action residual %.3g\n',rpm(k),min(trackingMAC(:,k)),max(actionResidual(:,k)));
end
assert(min(trackingMAC,[],'all')>.7 && max(actionResidual,[],'all')<1e-6);
o12=op;Phi12=o12.recovery*V;
% Independent mass-scaled QEP checks the final roots against the original pencil.
L=chol(full(o12.M),'lower');Kh=L\full(o12.K)/L.';Dh=L\full(o12.D)/L.';
scaled=eig([zeros(s.n),eye(s.n);-Kh,-Dh]);
independentError=zeros(n,1);
for j=1:n,independentError(j)=min(abs(scaled-lambda(j,end)))/abs(lambda(j,end));end
assert(max(independentError)<1e-6);
% Quantify the fact that MBC is not assumed to remove all periodic dependence.
azimuth=(0:30:330).'*pi/180;variation=zeros(numel(azimuth),3);
for k=1:numel(azimuth)
    oo=aero.turbine_mbc_operators(s,azimuth(k),12*pi/30);
    variation(k,:)=[norm(oo.M-o12.M,'fro')/norm(o12.M,'fro'), ...
        norm(oo.D-o12.D,'fro')/norm(o12.D,'fro'),norm(oo.K-o12.K,'fro')/norm(o12.K,'fro')];
end
% Elastic component energy and directional shape data support interpretation.
[~,~,cache,ar]=assembly.assemble_structural_matrices(md,cfg);energy=zeros(n,5,2);
for state=1:2
    if state==1,Phi=Phi0;else,Phi=Phi12;end
    for e=1:numel(cache)
        if ~cache(e).assembled,continue,end
        blade=md.mesh.elements.blade(e);col=1;if blade>0,col=1+blade;end
        q=Phi(cache(e).dofs,:);
        energy(:,col,state)=energy(:,col,state)+real(sum(conj(q).*(cache(e).KeGlobal*q),1)).';
    end
    energy(:,5,state)=real(sum(conj(Phi).*(ar.components.Kdrivetrain*Phi),1)).';
    energy(:,:,state)=energy(:,:,state)./sum(energy(:,:,state),2);
end
omega0=imag(lambda(:,1));omega12=imag(lambda(:,end));
report=struct('dimension',s.n,'rpm',rpm,'lambdaReal',real(lambda), ...
    'lambdaImag',imag(lambda),'omega0',omega0,'omega12',omega12, ...
    'period0',2*pi./omega0,'period12',2*pi./omega12,'trackingMAC',trackingMAC, ...
    'trackedIndex',trackedIndex,'actionResidual',actionResidual, ...
    'massScaledEigenvalueRelativeDifference',independentError, ...
    'azimuthSamples',azimuth,'relativeOperatorVariation',variation, ...
    'energyFractions0',energy(:,:,1),'energyFractions12',energy(:,:,2), ...
    'conditions',"Complete 804-coordinate structure; fixed base; no gravity, damping or aerodynamic force/tangent; 0 and 12 rpm; exact time-dependent structural operators transformed with homologous MBC and evaluated locally at azimuth zero. Spin prestress is the production unit-spin approximation. Not Floquet modes.");
xyz=md.mesh.nodes.xyz;elementNodes=[md.mesh.elements.nodeI md.mesh.elements.nodeJ];axisDirection=md.rotorAxis.direction;
save(fullfile(folder,'modes.mat'),'report','cfg','xyz','elementNodes','axisDirection','Phi0','Phi12','energy','V0','V','M','o0','o12','-v7');
fid=fopen(fullfile(folder,'summary.json'),'w');fprintf(fid,'%s\n',jsonencode(report,PrettyPrint=true));fclose(fid);
writetable(table((1:n).',omega0,2*pi./omega0,omega12,2*pi./omega12, ...
    trackedIndex(:,end),real(lambda(:,end)),100*(omega12./omega0-1), ...
    'VariableNames',{'branch','omega0_rad_s','period0_s','omega12_rad_s','period12_s', ...
    'frequencyOrder12','realLambda12_per_s','frequencyChange_percent'}),fullfile(folder,'comparison.csv'));
disp(readtable(fullfile(folder,'comparison.csv')));
fprintf('Min tracking MAC %.9g; independent max discrepancy %.3g\n',min(trackingMAC,[],'all'),max(independentError));
end
