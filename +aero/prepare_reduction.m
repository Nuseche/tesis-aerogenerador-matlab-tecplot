function [system,info]=prepare_reduction(system,options)
%PREPARE_REDUCTION Structural bases, independent of response snapshots.
info=struct('method',"none",'dimension',system.n,'frame',"fixed");
method="normal_modes";if isfield(options,'reductionMethod'),method=string(options.reductionMethod);end
if method=="normal_modes"&&(~isfield(options,'modalOrder')||options.modalOrder==0),return,end
M0=system.T.'*system.M*system.T;K0=system.T.'*system.Ke*system.T;
[~,ci]=rigid.rigid_constraint_matrix(system.model,system.model.rigidBodies,struct());
ids=ci.independentDofs(system.free);rng(20261128,'twister');
switch method
case "normal_modes"
 order=options.modalOrder;validateattributes(order,{'numeric'},{'scalar','integer','positive','<=',system.n});
 if order==system.n,[V,L]=eig(full(K0),full(M0));else,[V,L]=eigs(K0,M0,order,'smallestabs');end
 [~,ix]=sort(diag(L));V=V(:,ix);
case "craig_bampton"
 if system.cfg.aeroelastic.scope~="turbine",error('aero:ReductionMethod','Component reduction requires the turbine.');end
 order=options.bladeModes;validateattributes(order,{'numeric'},{'scalar','integer','positive','<=',210});
 inverse=zeros(system.ndof,1);inverse(ids)=1:system.n;
 interiors=inverse(system.model.bladeDofMap.map);boundary=setdiff((1:system.n).',interiors(:));
 V=zeros(system.n,numel(boundary)+3*order);V(boundary,1:numel(boundary))=eye(numel(boundary));
 for blade=1:3
  ii=interiors(:,blade);Kii=K0(ii,ii);Mii=M0(ii,ii);
  V(ii,1:numel(boundary))=-(Kii\K0(ii,boundary));
  if order==numel(ii),[phi,L]=eig(full(Kii),full(Mii));else,[phi,L]=eigs(Kii,Mii,order,'smallestabs');end
  [~,ix]=sort(diag(L));V(ii,numel(boundary)+(blade-1)*order+(1:order))=phi(:,ix);
 end
 info.boundaryDimension=numel(boundary);info.bladeModes=order;
otherwise,error('aero:ReductionMethod','Unknown reduction method.');
end
V=V/chol(V.'*M0*V);system.modalBasis=V;system.modalFrame="fixed";
if isfield(options,'modalFrame'),system.modalFrame=string(options.modalFrame);end
if ~ismember(system.modalFrame,["fixed" "corotating"]),error('aero:ModalFrame','Unknown modal frame.');end
if system.modalFrame=="corotating"
 if system.cfg.aeroelastic.scope~="turbine",error('aero:ModalFrame','The isolated model already uses rotating coordinates.');end
 system.independentFullDofs=ids;
end
if isfield(options,'cacheReducedOperators')&&options.cacheReducedOperators
 system.reducedCache=aero.prepare_reduced_cache(system);
end
info.method=method;info.dimension=size(V,2);info.frame=system.modalFrame;
info.massOrthogonalityError=norm(V.'*M0*V-eye(size(V,2)),'fro');
end
