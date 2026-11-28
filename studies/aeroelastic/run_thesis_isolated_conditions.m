function summary=run_thesis_isolated_conditions()
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
folder=fullfile(root,'runs','thesis_20261128','isolated');
rows={};
for condition=[1 2]
    if condition==1,U=1;omega=.7547;duration=400;else,U=18.2;omega=.7547;duration=20;end
    for dt=[.005 .0025]
        c=config_maza_isolated_blade(U,omega);c.aeroelastic.duration=duration;c.aeroelastic.dt=dt;c.aeroelastic.outputStride=round(.02/dt);
        c.aeroelastic.saveResults=false;c.aeroelastic.returnPartialOnDomainExit=true;
        r=run_aeroelastic(c);name=sprintf('isolated_U%g_dt%g',U,dt);save(fullfile(folder,[name '.mat']),'r','-v7.3');
        writetable(table(r.t,r.tipWindDisplacement,r.q(end,:).','VariableNames',{'time_s','tip_x_m','tip_twist_rad'}),fullfile(folder,[name '.csv']));
        rows(end+1,:)={U,omega,dt,r.status,r.lastAcceptedTime,r.summary.mean_m,r.summary.halfRange_m,r.maximumAcceptedRotation,r.maximumMechanicalResidual};
        summary=cell2table(rows,'VariableNames',{'wind_mps','omega_radps','dt_s','status','last_accepted_s','late_mean_m','late_half_range_m','maximum_rotation_rad','residual'});
        writetable(summary,fullfile(folder,'comparison_summary.csv'));disp(summary(end,:));
    end
end

end
