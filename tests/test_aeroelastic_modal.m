function tests=test_aeroelastic_modal
tests=functiontests(localfunctions);
end
function setupOnce(tc)
root=fileparts(fileparts(mfilename('fullpath')));addpath(root,fullfile(root,'cases'));
c=config_aeroelastic_snl100();c.rotor.speedRPM=12;c.gravity.enabled=true;
md=model.build_model(io.load_model_data(c),c);s=aero.prepare_structure(md,c);
[~,ci]=rigid.rigid_constraint_matrix(md,md.rigidBodies,struct());ids=ci.independentDofs(s.free);
[V,~]=eigs(s.T.'*s.Ke*s.T,s.T.'*s.M*s.T,24,'smallestabs');
V=V/chol(V.'*(s.T.'*s.M*s.T)*V);
r=s;r.modalBasis=V;r.modalFrame="corotating";r.independentFullDofs=ids;
data=aero.load_snl100();sec=aero.prepare_sections(md,c,data);
tc.TestData=struct('s',s,'r',r,'ids',ids,'V',V,'data',data,'sections',sec);
end
function testTimeDependentRecoveryDerivatives(tc)
s=tc.TestData.r;t=3.7;h=1e-4;
o=aero.structural_operators(s,t);p=aero.structural_operators(s,t+h);m=aero.structural_operators(s,t-h);
verifyLessThan(tc,norm((p.T-m.T)/(2*h)-o.Tdot,'fro')/norm(o.Tdot,'fro'),1e-7);
verifyLessThan(tc,norm((p.Tdot-m.Tdot)/(2*h)-o.Tddot,'fro')/norm(o.Tddot,'fro'),1e-7);
end
function testTransportedDynamicResidual(tc)
d=tc.TestData;t=4.1;o=aero.structural_operators(d.s,t);p=aero.structural_operators(d.r,t);
B=o.Q(d.ids,d.ids)*d.V;W=d.s.W(d.ids,d.ids);Bd=o.motion.omega*W*B;
Bdd=(o.motion.alpha*W+o.motion.omega^2*W*W)*B;
rng(17);eta=randn(24,1);v=randn(24,1);a=randn(24,1);
z=B*eta;zd=B*v+Bd*eta;zdd=B*a+2*Bd*v+Bdd*eta;
full=B.'*(o.M*zdd+o.D*zd+o.K*z-o.baseForce);
reduced=p.M*a+p.D*v+p.K*eta-p.baseForce;
verifyLessThan(tc,norm(full-reduced)/norm(full),1e-11);
end
function testTransportedForceUsesPhysicalVelocity(tc)
d=tc.TestData;t=4.1;o=aero.structural_operators(d.s,t);p=aero.structural_operators(d.r,t);
B=o.Q(d.ids,d.ids)*d.V;Bd=o.motion.omega*d.s.W(d.ids,d.ids)*B;
eta=1e-3*(1:24).';v=2e-3*cos(eta);
f=aero.evaluate_force(d.s,d.sections,d.data,t,B*eta,B*v+Bd*eta,o);
fr=aero.evaluate_force(d.r,d.sections,d.data,t,eta,v,p);
verifyLessThan(tc,norm(fr-B.'*f)/norm(fr),1e-11);
end
function testDomainUsesCurrentPhysicalRecovery(tc)
d=tc.TestData;o=aero.structural_operators(d.r,5);rows=reshape(d.s.model.dofs.node(:,4:6).',[],1);
verifyEqual(tc,o.rotationMap,o.T(rows,:));
end
function testCompleteConstantChangeOfCoordinates(tc)
d=tc.TestData;s=d.s;r=s;r.modalBasis=spdiags(logspace(-1,1,s.n).',0,s.n,s.n);
t=(2:.0025:2.02).';options=struct('outputStride',1,'maxElasticRotation',.2);
op=@(time)aero.structural_operators(s,time);rp=@(time)aero.structural_operators(r,time);
f=@(time,q,v,o)aero.evaluate_force(s,d.sections,d.data,time,q,v,o);
g=@(time,q,v,o)aero.evaluate_force(r,d.sections,d.data,time,q,v,o);
a=dynamics.weak_coupling_integrate(op,f,t,options);b=dynamics.weak_coupling_integrate(rp,g,t,options);
verifyLessThan(tc,norm(a.q-r.modalBasis*b.q,'fro')/norm(a.q,'fro'),1e-10);
verifyLessThan(tc,norm(a.qdd-r.modalBasis*b.qdd,'fro')/norm(a.qdd,'fro'),1e-10);
end
function testComponentReductionRetainsBoundaryStaticCompliance(tc)
s=tc.TestData.s;options=struct('reductionMethod',"craig_bampton",'bladeModes',8,'modalFrame',"corotating");
[r,info]=aero.prepare_reduction(s,options);verifyEqual(tc,info.dimension,198);
ids=tc.TestData.ids;inverse=zeros(s.ndof,1);inverse(ids)=1:s.n;
inside=inverse(s.model.bladeDofMap.map);boundary=setdiff((1:s.n).',inside(:));
K=s.T.'*s.Ke*s.T;rng(23);f=zeros(s.n,1);f(boundary)=randn(numel(boundary),1);
full=K\f;V=r.modalBasis;reduced=V*((V.'*K*V)\(V.'*f));
verifyLessThan(tc,norm(full-reduced)/norm(full),1e-7);
end
function testCachedOperatorsPreserveUnaveragedDynamics(tc)
s=tc.TestData.s;s.cfg.baseMotionFcn=@(t)struct('displacement',[t;0;0],'velocity',[1;0;0],'acceleration',[.2;-.3;.1]);
options=struct('reductionMethod',"craig_bampton",'bladeModes',8,'modalFrame',"corotating");
r=aero.prepare_reduction(s,options);c=r;c.reducedCache=aero.prepare_reduced_cache(r);
for t=[.37 3.43 7.14 12.78]
 a=aero.structural_operators(r,t,true);b=aero.structural_operators(c,t,true);
 for key=["M" "D" "K" "baseForce" "T" "Tdot" "Tddot" "Mfull" "Dfull" "Kfull" "fullBaseForce"]
  verifyLessThan(tc,norm(a.(key)-b.(key),'fro')/max(norm(a.(key),'fro'),1),2e-10,char(key));
 end
end
end
