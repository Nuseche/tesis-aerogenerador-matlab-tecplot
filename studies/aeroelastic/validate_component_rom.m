function validate_component_rom(group,order)
% Fixed structural basis: no training on any reference trajectory.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
folder=fullfile(root,'runs','rom_audit_20261128');refs=fullfile(root,'runs','thesis_20261128');
if nargin<2,order=24;end
switch string(group)
case "short",names=["rom_full_fine" "sensitivity_nominal" "wind_startup_dt_0.00125"];
case "arl",names=["seismic_ARL360_d32" "combined_ARL360_d32"];
case "tcu",names=["seismic_TCU052-N_d8" "combined_TCU052-N_d8"];
case "chy",names=["seismic_CHY023-W_d8" "combined_CHY023-W_d4"];
case "wind",names="wind_dt_0.0025";
otherwise,error('Unknown validation group');
end
for name=names
 out=fullfile(folder,sprintf('validation_%d_%s',order,name));
 if isfile(out+".mat"),continue,end
 saved=load(fullfile(refs,name+".mat"),'r');c=saved.r.configuration;
 c.aeroelastic.reductionMethod="craig_bampton";c.aeroelastic.bladeModes=order;
 c.aeroelastic.modalFrame="corotating";c.aeroelastic.cacheReducedOperators=true;
 c.aeroelastic.saveResults=false;c.aeroelastic.returnPartialOnDomainExit=true;
 fprintf('START %s order=%d\n',name,order);r=run_aeroelastic(c);
 save(out+".mat",'r','-v7.3');writetable(r.channels,out+".csv");
 fprintf('END %s order=%d status=%s last=%.9g seconds=%.3f\n',name,order,r.status,r.lastAcceptedTime,r.elapsedSeconds);
end
end
