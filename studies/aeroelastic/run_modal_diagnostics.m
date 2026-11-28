function run_modal_diagnostics(group)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
folder=fullfile(root,'runs','rom_audit_20261128');if ~isfolder(folder),mkdir(folder);end
saved=load(fullfile(root,'runs','thesis_20261128','rom_0.mat'),'r');base=saved.r.configuration;
base.aeroelastic.saveResults=false;base.aeroelastic.returnPartialOnDomainExit=true;
base.aeroelastic.outputStride=8;
jobs={};names={};
switch string(group)
case "complete"
 for order=[0 804]
  c=base;c.aeroelastic.modalOrder=order;c.aeroelastic.duration=.25;
  % A nonzero azimuth and angular acceleration exercise moving constraints.
  c.rotor.motionFcn=@(t)struct('azimuth',.6+.8*t+.1*t*t,'omega',.8+.2*t,'alpha',.2);
  jobs{end+1}=c;names{end+1}=sprintf('complete_%d',order);
 end
case "corotating"
 for m=[48 96 192 288 384]
  c=base;c.aeroelastic.modalOrder=m;c.aeroelastic.modalFrame="corotating";
  jobs{end+1}=c;names{end+1}=sprintf('corotating_%d',m);
 end
case "component"
 for m=[8 16 24 40 64]
  c=base;c.aeroelastic.reductionMethod="craig_bampton";c.aeroelastic.bladeModes=m;c.aeroelastic.modalFrame="corotating";
  jobs{end+1}=c;names{end+1}=sprintf('component_%d',m);
 end
case "cache_check"
 c=base;c.aeroelastic.reductionMethod="craig_bampton";c.aeroelastic.bladeModes=24;c.aeroelastic.modalFrame="corotating";c.aeroelastic.cacheReducedOperators=true;
 jobs{1}=c;names{1}='component_24_cached';
case "equal_dimension"
 c=base;c.aeroelastic.modalOrder=246;c.aeroelastic.modalFrame="corotating";
 jobs{1}=c;names{1}='corotating_246';
 c=base;c.aeroelastic.reductionMethod="craig_bampton";c.aeroelastic.bladeModes=24;c.aeroelastic.modalFrame="fixed";
 jobs{2}=c;names{2}='component_24_fixed';
case "fixed_fine"
 for m=[96 192]
  c=base;c.aeroelastic.modalOrder=m;c.aeroelastic.dt=.00125;c.aeroelastic.outputStride=16;
  jobs{end+1}=c;names{end+1}=sprintf('fixed_%d_fine',m);
 end
otherwise,error('Unknown diagnostic');
end
for j=1:numel(jobs)
 c=jobs{j};name=names{j};fprintf('START %s\n',name);file=fullfile(folder,[name '.mat']);
 if ~isfile(file),r=run_aeroelastic(c);save(file,'r','-v7.3');writetable(r.channels,fullfile(folder,[name '.csv']));
 else,z=load(file,'r');r=z.r;end
 fprintf('END %s status %s t=%g residual=%g\n',name,r.status,r.lastAcceptedTime,r.maximumMechanicalResidual);
end
end
