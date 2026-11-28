function report=audit_modal_projection()
% Audit eigenspaces and best approximations of the existing full trajectory.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(root,fullfile(root,'cases'));
folder=fullfile(root,'runs','rom_audit_20261128');if ~isfolder(folder),mkdir(folder);end
saved=load(fullfile(root,'runs','thesis_20261128','rom_0.mat'),'r');r=saved.r;cfg=r.configuration;
md=model.build_model(io.load_model_data(cfg),cfg);s=aero.prepare_structure(md,cfg);
[~,info]=rigid.rigid_constraint_matrix(md,md.rigidBodies,struct());ids=info.independentDofs(s.free);
W=s.W(ids,ids);o=aero.structural_operators(s,0);M0=o.M;K0=s.T.'*s.Ke*s.T;
[V,L]=eig(full(K0),full(M0),'vector');[L,ix]=sort(L);V=V(:,ix);V=V/chol(V.'*M0*V);
eigResidual=norm(K0*V-M0*V*diag(L),'fro')/norm(K0*V,'fro');massError=norm(V.'*M0*V-eye(s.n),'fro');
fprintf('Eigen residual %.4g; mass orthogonality %.4g; min eigenvalue %.4g\n',eigResidual,massError,min(L));
orders=[12 24 48 96 192 384];samples=1:10:numel(r.t);rows={};
for j=1:numel(samples)
 k=samples(j);t=r.t(k);op=aero.structural_operators(s,t);P=op.Q(ids,ids);q=r.q(:,k);
 denom=q.'*op.M*q;
 for m=orders
  for frame=["fixed" "corotating"]
   B=V(:,1:m);if frame=="corotating",B=P*B;end
   qp=B*((B.'*op.M*B)\(B.'*op.M*q));e=q-qp;
   rows(end+1,:)={t,m,frame,100*sqrt(max(e.'*op.M*e,0)/max(denom,eps))}; %#ok<AGROW>
  end
 end
end
projection=cell2table(rows,'VariableNames',{'time_s','modes','frame','best_mass_norm_error_percent'});
writetable(projection,fullfile(folder,'projection.csv'));
report=struct('eigenResidual',eigResidual,'massOrthogonalityError',massError,'projection',projection);
save(fullfile(folder,'basis_audit.mat'),'V','L','M0','K0','ids','W','report','cfg');
disp(projection(projection.time_s==r.t(end),:));
end
