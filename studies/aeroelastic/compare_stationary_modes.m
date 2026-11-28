function report=compare_stationary_modes(folder)
%COMPARE_STATIONARY_MODES Full turbine vs accepted 294-coordinate component ROM.
% Same structural implementation as the coupled campaigns, evaluated at rest.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(root,fullfile(root,'cases'));
if nargin<1,folder=fullfile(root,'runs','stationary_modes_20261128');end
if ~isfolder(folder),mkdir(folder);end
cfg=config_aeroelastic_snl100();cfg.rotor.speedRPM=0;
cfg.rotor.azimuthRad=0;cfg.rotor.rampSeconds=0;
cfg.gravity.enabled=false;cfg.damping.alpha=0;cfg.damping.beta=0;
cfg.aerodynamics.windVelocity=[0 0 0];cfg.aeroelastic.saveResults=false;
md=model.build_model(io.load_model_data(cfg),cfg);
s=aero.prepare_structure(md,cfg);op=aero.structural_operators(s,0);
assert(norm(op.baseForce)==0 && norm(op.D,'fro')==0);
assert(norm(op.Tdot,'fro')==0 && norm(op.Tddot,'fro')==0);
M=op.M;K=op.K;
[V,L]=eig(full(K),full(M),'vector');[L,order]=sort(L);V=V(:,order);
assert(isreal(V) && all(L>0));
V=V./sqrt(sum(V.*(M*V),1));
options=struct('reductionMethod',"craig_bampton",'bladeModes',40, ...
    'modalFrame',"corotating",'cacheReducedOperators',false);
[sr,basisInfo]=aero.prepare_reduction(s,options);B=sr.modalBasis;
opr=aero.structural_operators(sr,0);
[Y,Lr]=eig(full(opr.K),full(opr.M),'vector');[Lr,order]=sort(Lr);Y=Y(:,order);
Y=Y./sqrt(sum(Y.*(opr.M*Y),1));Vr=B*Y;
assert(s.n==804 && size(B,2)==294 && isreal(Y) && all(Lr>0));
% Match using a 24-mode buffer; do not identify modes by frequency alone.
n=12;nb=24;MAC=abs(V(:,1:nb).'*M*Vr(:,1:nb)).^2;
[bestMAC,match]=max(MAC(1:n,:),[],2);
assert(numel(unique(match))==n && min(bestMAC)>.95);
for j=1:n
    if V(:,j).'*M*Vr(:,match(j))<0
        Vr(:,match(j))=-Vr(:,match(j));Y(:,match(j))=-Y(:,match(j));
    end
end
Phi=op.T*V(:,1:n);PhiR=op.T*Vr(:,match);
fullResidual=norm(K*V(:,1:n)-M*V(:,1:n)*diag(L(1:n)),'fro')/ ...
    norm(M*V(:,1:n)*diag(L(1:n)),'fro');
reducedResidual=norm(opr.K*Y(:,match)-opr.M*Y(:,match)*diag(Lr(match)),'fro')/ ...
    norm(opr.M*Y(:,match)*diag(Lr(match)),'fro');
assert(fullResidual<1e-7 && reducedResidual<1e-7);
assert(norm(opr.M-B.'*M*B,'fro')/norm(opr.M,'fro')<1e-12);
assert(norm(opr.K-B.'*K*B,'fro')/norm(opr.K,'fro')<1e-12);
% Component strain energies and translational patterns support descriptions.
[~,~,cache,assemblyReport]=assembly.assemble_structural_matrices(md,cfg);
energy=zeros(n,5);energyR=energy;
for e=1:numel(cache)
    if ~cache(e).assembled,continue,end
    blade=md.mesh.elements.blade(e);col=1;
    if blade>0,col=1+blade;end
    q=Phi(cache(e).dofs,:);qr=PhiR(cache(e).dofs,:);
    energy(:,col)=energy(:,col)+sum(q.*(cache(e).KeGlobal*q),1).';
    energyR(:,col)=energyR(:,col)+sum(qr.*(cache(e).KeGlobal*qr),1).';
end
energy(:,5)=sum(Phi.*(assemblyReport.components.Kdrivetrain*Phi),1).';
energyR(:,5)=sum(PhiR.*(assemblyReport.components.Kdrivetrain*PhiR),1).';
energy=energy./sum(energy,2);energyR=energyR./sum(energyR,2);
xyz=md.mesh.nodes.xyz;nodeDofs=md.dofs.node;
elementNodes=[md.mesh.elements.nodeI md.mesh.elements.nodeJ];
elementBlade=md.mesh.elements.blade;axisDirection=md.rotorAxis.direction;
omega=sqrt(L(1:n));omegaROM=sqrt(Lr(match));
report=struct('fullDimension',804,'reducedDimension',294,'modesDisplayed',n, ...
    'omegaFull',omega,'omegaROM',omegaROM,'frequencyHz',omega/(2*pi), ...
    'periodFull',2*pi./omega,'periodROM',2*pi./omegaROM, ...
    'matchedROMIndex',match,'MAC',bestMAC,'relativeFrequencyErrorPercent', ...
    100*(omegaROM./omega-1),'fullEigenResidual',fullResidual, ...
    'reducedEigenResidual',reducedResidual,'basis',basisInfo, ...
    'energyFractionsFull',energy,'energyFractionsROM',energyR, ...
    'conditions',"zero spin and azimuth; no gravity, prestress, damping or aerodynamic load/tangent; fixed base; pitch zero");
save(fullfile(folder,'modes.mat'),'report','cfg','xyz','nodeDofs','elementNodes', ...
    'elementBlade','axisDirection','Phi','PhiR','M','K','B','V','Y','L','Lr','energy','energyR','-v7');
fid=fopen(fullfile(folder,'summary.json'),'w');fprintf(fid,'%s\n',jsonencode(report,PrettyPrint=true));fclose(fid);
writetable(table((1:n).',omega,2*pi./omega,match,omegaROM,2*pi./omegaROM,bestMAC, ...
    100*(omegaROM./omega-1),'VariableNames',{'mode','omegaFull_rad_s','periodFull_s', ...
    'ROMmode','omegaROM_rad_s','periodROM_s','MAC','frequencyError_percent'}),fullfile(folder,'comparison.csv'));
disp(report);disp(readtable(fullfile(folder,'comparison.csv')));
end
