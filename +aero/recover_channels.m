function channels=recover_channels(result,system)
%RECOVER_CHANNELS Physical relative motions, absolute acceleration and reactions.
% Reactions use the exchanged predictor load actually used by Newmark, not
% a separately recomputed load at the corrected state.
md=system.model;nt=numel(result.t);Y=zeros(nt,11);res=zeros(nt,1);
hub=md.dofs.node(find(md.mesh.nodes.id==130,1),:);
nac=md.dofs.node(find(md.mesh.nodes.id==129,1),:);
tip=md.dofs.node(find(md.mesh.nodes.id==56,1),:);
base=md.dofs.node(find(md.mesh.nodes.id==1,1),:);
for k=1:nt
    op=aero.structural_operators(system,result.t(k),true);
    q=op.T*result.q(:,k);
    v=op.T*result.qd(:,k)+op.Tdot*result.q(:,k);
    acc=op.T*result.qdd(:,k)+2*op.Tdot*result.qd(:,k)+op.Tddot*result.q(:,k);
    absolute=acc+op.Gamma*op.ground.acceleration;
    f=op.fullBaseForce+result.fullAerodynamicForce(:,k);
    reaction=op.Mfull*acc+op.Dfull*v+op.Kfull*q-f;
    res(k)=norm(op.T.'*reaction)/max(norm(op.T.'*(op.Mfull*acc))+norm(op.T.'*(op.Dfull*v))+norm(op.T.'*(op.Kfull*q))+norm(op.T.'*f),eps);
    Y(k,:)=[q(hub(1:2)).',q(tip(1)),absolute(nac(1:2)).',reaction(base(4:6)).',norm(q(tip(4:6))),norm(result.fullAerodynamicForce(reshape(md.dofs.node(:,1:3),[],1),k)),norm(result.fullAerodynamicForce(reshape(md.dofs.node(:,4:6),[],1),k))];
end
channels=array2table([result.t Y],'VariableNames',{'time_s','hub_x_m','hub_y_m','tip1_x_m', ...
    'nacelle_ax_mps2','nacelle_ay_mps2','base_Mx_Nm','base_My_Nm','base_Mz_Nm','tip1_rotation_rad','nodal_aero_force_norm_N','nodal_aero_moment_norm_Nm'});
channels.Properties.UserData=struct('maximumProjectedResidual',max(res), ...
    'acceleration','inertial translation acceleration of nonrotating nacelle', ...
    'reaction','support balance using the exchanged predictor force');
end
