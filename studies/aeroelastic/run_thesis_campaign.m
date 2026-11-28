function summary=run_thesis_campaign(group,folder,selection)
%RUN_THESIS_CAMPAIGN Recompute thesis responses with motion-dependent section loads.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
if nargin<1,group="environment";end
if nargin<2,folder=fullfile(root,'runs','thesis_20261128');end
if ~isfolder(folder),mkdir(folder);end
input=fullfile(root,'studies','measured_inputs','tables');
wind=readmatrix(fullfile(input,'wind_DTU_s70u_SI.csv'));
windFcn=@(t,~)[interp1(wind(:,1),wind(:,2),t,'linear') 0 0];
cfg=config_aeroelastic_snl100();cfg.rotor.speedRPM=12;
cfg.damping.alpha=.02284795;cfg.damping.beta=.001446863;
cfg.aeroelastic.saveResults=false;cfg.aeroelastic.returnPartialOnDomainExit=true;
cfg.aerodynamics.windVelocity=windFcn;
jobs={};names={};
switch string(group)
case "environment"
    for dt=[.01 .005]
        c=cfg;c.aeroelastic.duration=wind(end,1);c.aeroelastic.dt=dt;
        jobs{end+1}=c;names{end+1}=sprintf('wind_dt_%g',dt);
    end
    for record=["ARL360" "CHY023-W" "TCU052-N"]
        raw=readmatrix(fullfile(input,record+"_SI.csv"));native=median(diff(raw(:,1)));
        [motion,audit]=aero.record_base_motion(raw(:,1),raw(:,2),[0;1;0]);
        for kind=["seismic" "combined"]
            divisors=[4 8];
            if record=="CHY023-W"&&kind=="combined",divisors=[2 4];end
            for divisor=divisors
                c=cfg;c.aeroelastic.duration=raw(end,1);c.aeroelastic.dt=round(native/divisor,9);
                c.baseMotionFcn=motion;c.baseMotionAudit=audit;
                c.inputRecord=record;c.inputDirection=[0;1;0];c.inputSamplingSeconds=native;
                if kind=="seismic",c.aerodynamics.windVelocity=[0 0 0];end
                jobs{end+1}=c;names{end+1}=sprintf('%s_%s_d%d',kind,record,divisor);
            end
        end
    end
case "chy_resolution"
    raw=readmatrix(fullfile(input,'CHY023-W_SI.csv'));
    [motion,audit]=aero.record_base_motion(raw(:,1),raw(:,2),[0;1;0]);
    c=cfg;c.aeroelastic.duration=raw(end,1);c.aeroelastic.dt=.002;
    c.baseMotionFcn=motion;c.baseMotionAudit=audit;c.inputRecord="CHY023-W";
    c.inputDirection=[0;1;0];c.inputSamplingSeconds=.004;
    jobs{1}=c;names{1}='combined_CHY023-W_d2';
case "arl_refinement"
    raw=readmatrix(fullfile(input,'ARL360_SI.csv'));
    [motion,audit]=aero.record_base_motion(raw(:,1),raw(:,2),[0;1;0]);
    for kind=["seismic" "combined"]
        for divisor=[16 32]
            c=cfg;c.aeroelastic.duration=raw(end,1);c.aeroelastic.dt=.02/divisor;
            c.baseMotionFcn=motion;c.baseMotionAudit=audit;c.inputRecord="ARL360";
            c.inputDirection=[0;1;0];c.inputSamplingSeconds=.02;
            if kind=="seismic",c.aerodynamics.windVelocity=[0 0 0];end
            jobs{end+1}=c;names{end+1}=sprintf('%s_ARL360_d%d',kind,divisor);
        end
    end
case "wind_startup"
    c=cfg;c.aeroelastic.duration=20;c.aeroelastic.dt=.00125;
    jobs{1}=c;names{1}='wind_startup_dt_0.00125';
case "wind_refinement"
    c=cfg;c.aeroelastic.duration=wind(end,1);c.aeroelastic.dt=.0025;
    jobs{1}=c;names{1}='wind_dt_0.0025';
case "sensitivity_time"
    c=cfg;c.aerodynamics.windVelocity=[6.134 0 0];
    c.aeroelastic.duration=20;c.aeroelastic.dt=.00125;
    jobs{1}=c;names{1}='sensitivity_nominal_fine';
case "rom"
    cfg.aerodynamics.windVelocity=[6.134 0 0];cfg.aeroelastic.duration=8;
    cfg.baseMotionFcn=@syntheticBase;
    for order=[0 12 24 48 96 192]
        c=cfg;c.aeroelastic.dt=.0025;c.aeroelastic.modalOrder=order;
        jobs{end+1}=c;names{end+1}=sprintf('rom_%d',order);
    end
    c=cfg;c.aeroelastic.dt=.00125;jobs{end+1}=c;names{end+1}='rom_full_fine';
case "quadrature"
    cfg.aerodynamics.windVelocity=[6.134 0 0];cfg.aeroelastic.duration=20;cfg.aeroelastic.dt=.0025;
    for ng=[2 4 8]
        c=cfg;c.aerodynamics.gaussPoints=ng;jobs{end+1}=c;names{end+1}=sprintf('gauss_%d',ng);
    end
case "sensitivity_refinement"
    cfg.aerodynamics.windVelocity=[6.134 0 0];cfg.aeroelastic.duration=20;cfg.aeroelastic.dt=.0025;
    for param=["rotor_speed" "blade_stiffness"]
        for sign=[-1 1]
            c=cfg;factor=1+sign*.005;
            if param=="rotor_speed",c.rotor.speedRPM=12*factor;
            else,c.aeroelastic.propertyFactors=struct(param,factor);end
            jobs{end+1}=c;names{end+1}=sprintf('sensitivity_%s_%g',param,sign*.005);
        end
    end
case "sensitivity"
    cfg.aerodynamics.windVelocity=[6.134 0 0];cfg.aeroelastic.duration=20;cfg.aeroelastic.dt=.0025;
    jobs{1}=cfg;names{1}='sensitivity_nominal';
    for param=["wind" "rotor_speed" "blade_density" "blade_stiffness" "damping"]
        for h=[.02 .01]
            for sign=[-1 1]
                c=cfg;factor=1+sign*h;
                switch param
                case "wind",c.aerodynamics.windVelocity=[6.134*factor 0 0];
                case "rotor_speed",c.rotor.speedRPM=12*factor;
                case "damping",c.damping.alpha=cfg.damping.alpha*factor;c.damping.beta=cfg.damping.beta*factor;
                otherwise,c.aeroelastic.propertyFactors=struct(param,factor);
                end
                jobs{end+1}=c;names{end+1}=sprintf('sensitivity_%s_%g',param,sign*h);
            end
        end
    end
otherwise,error('Unknown group');
end
if nargin>=3&&strlength(selection)>0
    keep=contains(string(names),selection);jobs=jobs(keep);names=names(keep);
    group=string(group)+"_"+string(selection);
end
rows={};
for j=1:numel(jobs)
    c=jobs{j};c.aeroelastic.outputStride=max(1,round(.02/c.aeroelastic.dt));
    if isfield(c,'inputSamplingSeconds'),c.aeroelastic.outputStride=max(1,round(c.inputSamplingSeconds/2/c.aeroelastic.dt));end
    name=names{j};file=fullfile(folder,[name '.mat']);
    fprintf('%s %d/%d: %s dt=%g duration=%g\n',group,j,numel(jobs),name,c.aeroelastic.dt,c.aeroelastic.duration);
    if isfile(file),saved=load(file,'r');r=saved.r;else
        r=run_aeroelastic(c);save(file,'r','-v7.3');
        writetable(r.channels,fullfile(folder,[name '.csv']));
    end
    Y=r.channels;H=hypot(Y.hub_x_m,Y.hub_y_m);A=hypot(Y.nacelle_ax_mps2,Y.nacelle_ay_mps2);B=hypot(Y.base_Mx_Nm,Y.base_My_Nm);
    rows(end+1,:)={string(name),c.aeroelastic.dt,c.aeroelastic.duration,string(r.status),r.lastAcceptedTime, ...
        max(H),max(A),max(B),sqrt(trapz(r.t,H.^2)/r.t(end)), ...
        r.maximumAcceptedRotation,r.maximumMechanicalResidual,r.channels.Properties.UserData.maximumProjectedResidual, ...
        r.elapsedSeconds,r.basisSeconds,size(r.q,1)}; %#ok<AGROW>
    summary=cell2table(rows,'VariableNames',{'case_name','dt_s','requested_duration_s','status','last_accepted_s', ...
        'peak_hub_H_m','peak_nacelle_aH_mps2','peak_base_MH_Nm','rms_hub_H_m','max_rotation_rad', ...
        'mechanical_residual','projected_recovery_residual','integration_seconds','basis_seconds','dofs'});
    writetable(summary,fullfile(folder,string(group)+"_summary.csv"));disp(summary(end,:));
end
end
function g=syntheticBase(t)
A=[.003;.0018;0];w=2*pi*[.65;.90;0];s=sin(w*t);c=cos(w*t);
g=struct('displacement',A.*s.^3,'velocity',3*A.*w.*s.^2.*c, ...
    'acceleration',3*A.*w.^2.*(2*s.*c.^2-s.^3));
end
