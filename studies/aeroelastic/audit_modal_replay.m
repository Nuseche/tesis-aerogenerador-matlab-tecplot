function audit_modal_replay()
% Diagnostic only: replay identical stored aerodynamic forces to isolate feedback.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
folder=fullfile(root,'runs','rom_audit_20261128');z=load(fullfile(root,'runs','thesis_20261128','rom_0.mat'),'r');cfg=z.r.configuration;
cfg.aeroelastic.saveResults=false;cfg.aeroelastic.outputStride=1;
file=fullfile(folder,'replay_reference.mat');
if ~isfile(file),r=run_aeroelastic(cfg);save(file,'r','-v7.3');else,z=load(file,'r');r=z.r;end
ref=r;md=model.build_model(io.load_model_data(cfg),cfg);original=aero.prepare_structure(md,cfg);
for mode=["full" "fixed" "corotating" "component"]
 options=cfg.aeroelastic;options.outputStride=8;
 if mode=="full",options.modalOrder=0;
 elseif mode=="component",options.reductionMethod="craig_bampton";options.bladeModes=16;options.modalFrame="corotating";
 else,options.modalOrder=192;options.modalFrame=mode;end
 [s,info]=aero.prepare_reduction(original,options);
 op=@(t)aero.structural_operators(s,t);force=@(t,q,v,o)knownForce(t,q,v,o,ref);
 r=dynamics.weak_coupling_integrate(op,force,ref.t,options);r.configuration=cfg;r.reductionInfo=info;
 r.channels=aero.recover_channels(r,s);name="replay_"+mode;
 save(fullfile(folder,name+".mat"),'r','-v7.3');writetable(r.channels,fullfile(folder,name+".csv"));
 fprintf('%s %s %g\n',name,r.status,r.lastAcceptedTime);
end
end
function [f,report]=knownForce(t,q,~,op,ref)
k=round(t/(ref.t(2)-ref.t(1)))+1;assert(abs(t-ref.t(k))<1e-9);
full=ref.fullAerodynamicForce(:,k);f=op.T.'*full;
report=struct('fullForce',full,'alphaRad',0,'maxElasticRotation',max(vecnorm(reshape(op.rotationMap*q,3,[]),2,1)));
end
