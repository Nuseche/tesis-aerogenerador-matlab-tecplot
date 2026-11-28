function report=verify_rotor_boundary_modes(folder)
%VERIFY_ROTOR_BOUNDARY_MODES Separate locked/free diagnostic; production unchanged.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
if nargin<1,folder=fullfile(root,'runs','rotor_boundary_20261128');end
if ~isfolder(folder),mkdir(folder);end
cfg=config_aeroelastic_snl100();cfg.gravity.enabled=false;cfg.damping.alpha=0;cfg.damping.beta=0;
cfg.rotor.rampSeconds=0;cfg.rotor.azimuthRad=0;cfg.rotor.speedRPM=12;
md=model.build_model(io.load_model_data(cfg),cfg);s=aero.prepare_structure(md,cfg);
a=md.rotorAxis.direction(:);a=a/norm(a);T=s.T;M=T.'*s.M*T;K=T.'*s.Ke*T;
[B,dofs]=assembly.drivetrain_relative_kinematics(md,129,130);
H=sparse(6,s.ndof);H(:,dofs)=B;h=[zeros(1,3),a.']*H*T;
% Exact scalar lock; no artificial large penalty spring.
N=null(full(h));Ml=N.'*M*N;Kl=N.'*K*N;
locked=modal.solve_conservative_modes(Ml,Kl,struct('number',12,'tolerance',1e-12));
assert(all(locked.eigenvalues>0));PhiLocked=T*N*locked.modes;
% Release axial relative rotation only, preserving the transverse law.
K6=diag(cfg.drivetrain.stiffness);
if isfield(cfg.drivetrain,'orientation') && ~isempty(cfg.drivetrain.orientation)
    Q=blkdiag(cfg.drivetrain.orientation,cfg.drivetrain.orientation);K6=Q.'*K6*Q;
end
P=blkdiag(eye(3),eye(3)-a*a.');Kfree=s.Ke-H.'*K6*H+H.'*(P.'*K6*P)*H;
Kf=T.'*Kfree*T;Kf=(Kf+Kf.')/2;
% Analytic infinitesimal rigid rotation of rotor about its own axis.
xyz=md.mesh.nodes.xyz;ids=md.mesh.nodes.id;hub=xyz(ids==130,:).';rfull=zeros(s.ndof,1);
for row=s.rotatingNodes(:).'
    d=md.dofs.node(row,:);rfull(d(1:3))=cross(a,xyz(row,:).'-hub);rfull(d(4:6))=a;
end
r=T\rfull;compatibility=norm(T*r-rfull)/norm(rfull);
zeroResidual=norm(Kf*r)/(norm(Kf,'fro')*norm(r));
% Deflate the known null vector in mass-whitened coordinates; do not round a small root to zero.
L=chol(full(M),'lower');rw=L.'*r;U=null(rw.');Kh=L\full(Kf)/L.';
[W,ee]=eig(U.'*Kh*U,'vector');[ee,ix]=sort(real(ee));assert(ee(1)>0);
Vf=L.'\(U*W(:,ix(1:12)));PhiFree=T*Vf;PhiZero=T*r;
rawEig=sort(eig((Kh+Kh.')/2));
assert(compatibility<1e-10 && zeroResidual<1e-12);
assert(abs(rawEig(1))<1e-5 && rawEig(2)>.1);
% Proportional damping: same 0.2 and 2 Hz targets, varied target ratios.
ratios=[0 .005 .01 .02 .05];omegaTargets=2*pi*[.2 2];
alpha=2*ratios*prod(omegaTargets)/sum(omegaTargets);beta=2*ratios/sum(omegaTargets);
w=locked.omegaRadPerSec(:);zeta=(alpha./w+beta.*w)/2;
lockedPoles=-zeta.*w+1i*w.*sqrt(1-zeta.^2);
spinPoles=zeros(12,numel(ratios));spinComplexity=spinPoles;spinResidual=spinPoles;dampingMAC=spinPoles;
base=aero.turbine_mbc_operators(s,0,12*pi/30);
ref=modal.solve_quadratic_modes(base.M,base.D,base.K,struct('number',30,'tolerance',1e-12));
V=ref.modes(:,1:12);
for k=1:numel(ratios)
    sd=s;sd.C=alpha(k)*s.M+beta(k)*s.Ke;sd.Cr=alpha(k)*s.Mr+beta(k)*s.Kr;
    op=aero.turbine_mbc_operators(sd,0,12*pi/30);
    modes=modal.solve_quadratic_modes(op.M,op.D,op.K,struct('number',30,'tolerance',1e-12));
    mac=modal.modal_assurance_criterion(V,modes.modes,base.M);ix=modal.optimal_assignment(mac);
    for j=1:12,dampingMAC(j,k)=mac(j,ix(j));end
    V=modes.modes(:,ix);spinPoles(:,k)=modes.eigenvalues(ix);
    if k==3,PhiSpinDamped=op.recovery*V;end
    for j=1:12
        v=V(:,j);ell=spinPoles(j,k);
        spinResidual(j,k)=norm(ell^2*op.M*v+ell*op.D*v+op.K*v)/(abs(ell)^2*norm(op.M*v)+abs(ell)*norm(op.D*v)+norm(op.K*v));
        % Minimum imaginary mass norm over a global phase; 0 means a real shape up to phase.
        spinComplexity(j,k)=sqrt(max(0,(real(v'*op.M*v)-abs(v.'*op.M*v))/(2*real(v'*op.M*v))));
    end
end
assert(max(spinResidual,[],'all')<1e-6);
[~,~,cache,ar]=assembly.assemble_structural_matrices(md,cfg);energyLocked=zeros(12,5);
for e=1:numel(cache)
    if ~cache(e).assembled,continue,end
    col=1;blade=md.mesh.elements.blade(e);if blade>0,col=1+blade;end
    q=PhiLocked(cache(e).dofs,:);energyLocked(:,col)=energyLocked(:,col)+real(sum(conj(q).*(cache(e).KeGlobal*q),1)).';
end
energyLocked(:,5)=real(sum(conj(PhiLocked).*(ar.components.Kdrivetrain*PhiLocked),1)).';
energyLocked=energyLocked./sum(energyLocked,2);
lockedResidual=zeros(12,numel(ratios));
for k=1:numel(ratios)
 for j=1:12
  v=locked.modes(:,j);ell=lockedPoles(j,k);C=alpha(k)*Ml+beta(k)*Kl;
  lockedResidual(j,k)=norm(ell^2*Ml*v+ell*C*v+Kl*v)/(abs(ell)^2*norm(Ml*v)+abs(ell)*norm(C*v)+norm(Kl*v));
 end
end
assert(max(lockedResidual,[],'all')<1e-6);
% Physical mass in fixed nodal axes, over two revolutions at 12 rpm.
time=linspace(0,10,81).';massVariation=zeros(numel(time),2);massPeriodError=massVariation;
op0=aero.structural_operators(s,0);candidate=full(op0.Mfull);
opQuarter=aero.structural_operators(s,.625);difference=abs(full(opQuarter.Mfull)-candidate);
[~,idx]=max(difference(:));[ii,jj]=ind2sub(size(candidate),idx);massEntry=zeros(numel(time),1);
for k=1:numel(time)
    op=aero.structural_operators(s,time(k));opT=aero.structural_operators(s,time(k)+5);
    massVariation(k,:)=[norm(op.Mfull-op0.Mfull,'fro')/norm(op0.Mfull,'fro'),norm(op.M-op0.M,'fro')/norm(op0.M,'fro')];
    massPeriodError(k,:)=[norm(opT.Mfull-op.Mfull,'fro')/norm(op.Mfull,'fro'),norm(opT.M-op.M,'fro')/norm(op.M,'fro')];
    massEntry(k)=op.Mfull(ii,jj);
end
assert(max(massPeriodError,[],'all')<1e-12 && max(massVariation(:,1))>1e-4);
report=struct('lockedDimension',size(N,2),'freeDimension',s.n,'omegaLocked',w, ...
    'omegaFreeElastic',sqrt(ee(1:12)),'rawFreeEigenvaluesFirst',rawEig(1:13), ...
    'zeroModeCompatibility',compatibility,'zeroModeResidual',zeroResidual, ...
    'ratios',ratios,'alpha',alpha,'beta',beta,'lockedDampingRatios',zeta, ...
    'lockedPoleReal',real(lockedPoles),'lockedPoleImag',imag(lockedPoles), ...
    'spinPoleReal',real(spinPoles),'spinPoleImag',imag(spinPoles), ...
    'dampingMAC',dampingMAC,'lockedResidual',lockedResidual,'energyLocked',energyLocked,'spinComplexity',real(spinComplexity),'spinResidual',real(spinResidual), ...
    'time',time,'massVariation',massVariation,'massPeriodError',massPeriodError, ...
    'massEntryIndices',[ii jj],'massEntry',massEntry, ...
    'conditions','Separate zero-speed locked/free diagnostic, fixed base, no gravity/aerodynamics/prestress. Lock is exact relative axial rotation constraint. Free case releases only axial spring via orthogonal projection. Production finite connection and prescribed speed unchanged. Damped 12 rpm QEP is local homologous MBC, not Floquet.');
elementNodes=[md.mesh.elements.nodeI md.mesh.elements.nodeJ];axisDirection=a;
save(fullfile(folder,'modes.mat'),'report','xyz','elementNodes','axisDirection','PhiLocked','PhiFree','PhiZero','PhiSpinDamped','-v7');
fid=fopen(fullfile(folder,'summary.json'),'w');fprintf(fid,'%s\n',jsonencode(report,PrettyPrint=true));fclose(fid);
fprintf('Locked first %.9g rad/s; free residual %.3g; raw zero %.3g; periodic error %.3g\n',w(1),zeroResidual,rawEig(1),max(massPeriodError,[],'all'));
end
