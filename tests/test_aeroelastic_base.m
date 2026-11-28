function tests=test_aeroelastic_base
tests=functiontests(localfunctions);
end
function setupOnce(tc)
root=fileparts(fileparts(mfilename('fullpath')));addpath(root);addpath(fullfile(root,'cases'));
cfg=config_aeroelastic_snl100();cfg.gravity.enabled=false;
md=model.build_model(io.load_model_data(cfg),cfg);
tc.TestData=struct('cfg',cfg,'system',aero.prepare_structure(md,cfg),'data',aero.load_snl100());
end
function testProjectedBaseInertia(tc)
s=tc.TestData.system;o=aero.structural_operators(s,.3);
g=struct('displacement',[0;0;0],'velocity',[.1;.2;0],'acceleration',[.4;-.8;.1]);
s.cfg.baseMotionFcn=@(~)g;p=aero.structural_operators(s,.3);
verifyEqual(tc,p.M,o.M);verifyEqual(tc,p.D,o.D);verifyEqual(tc,p.K,o.K);
verifyLessThan(tc,norm(p.baseForce-o.baseForce+o.T.'*o.Mfull*o.Gamma*g.acceleration),1e-8);
end
function testGalileanRelativeFlowAndPositions(tc)
d=tc.TestData;cfg=d.cfg;s=d.system;sections=aero.prepare_sections(s.model,cfg,d.data);
g=struct('displacement',[2;-3;1],'velocity',[1.1;-.2;.3],'acceleration',zeros(3,1));
cfg.aerodynamics.windVelocity=[4 2 1];m=aero.rotor_motion(.4,cfg);
[f,a]=aero.section_loads(sections,d.data,zeros(s.ndof,1),zeros(s.ndof,1),.4,m,cfg);
cfg.baseMotionFcn=@(~)g;cfg.aerodynamics.windVelocity=cfg.aerodynamics.windVelocity+g.velocity.';
[ff,b]=aero.section_loads(sections,d.data,zeros(s.ndof,1),zeros(s.ndof,1),.4,m,cfg);
verifyEqual(tc,ff,f,'RelTol',1e-12);verifyEqual(tc,b.positions,a.positions+g.displacement.','AbsTol',1e-12);
end
function testBaseMotionWindUsesAbsolutePosition(tc)
d=tc.TestData;cfg=d.cfg;s=d.system;cfg.baseMotionFcn=@(~)struct('displacement',[0;0;5],'velocity',zeros(3,1),'acceleration',zeros(3,1));
cfg.aerodynamics.windVelocity=@(~,x)[x(:,3),zeros(size(x,1),2)];
sections=aero.prepare_sections(s.model,cfg,d.data);
[~,r]=aero.section_loads(sections,d.data,zeros(s.ndof,1),zeros(s.ndof,1),0,aero.rotor_motion(0,cfg),cfg);
verifyEqual(tc,r.windVelocity(:,1),r.positions(:,3));
end
function testRecoveredBalance(tc)
cfg=tc.TestData.cfg;cfg.aeroelastic.duration=.02;cfg.aeroelastic.dt=.0025;cfg.aeroelastic.saveResults=false;
cfg.baseMotionFcn=@(t)struct('displacement',[.01*sin(t);0;0],'velocity',[.01*cos(t);0;0],'acceleration',[-.01*sin(t);0;0]);
r=run_aeroelastic(cfg);verifyEqual(tc,r.status,"completed");
verifyLessThan(tc,r.channels.Properties.UserData.maximumProjectedResidual,1e-10);
verifyTrue(tc,all(isfinite(r.channels{:,:}),'all'));
end
function testRecordAntiderivatives(tc)
[fun,audit]=aero.record_base_motion([0;1;2],[1;3;5],[0;1;0]);
for t=[0 .3 1 1.4 2]
    g=fun(t);verifyEqual(tc,g.acceleration,[0;1+2*t;0],'AbsTol',1e-14);
    verifyEqual(tc,g.velocity,[0;t+t^2;0],'AbsTol',1e-14);
    verifyEqual(tc,g.displacement,[0;t^2/2+t^3/3;0],'AbsTol',1e-14);
end
verifyEqual(tc,audit.final_velocity_mps,6,'AbsTol',1e-14);
end
function testModalMotionFeedbackAndVirtualPower(tc)
d=tc.TestData;s=d.system;sec=aero.prepare_sections(s.model,s.cfg,d.data);o=aero.structural_operators(s,2);
rng(3);V=randn(size(o.M,1),8)/sqrt(size(o.M,1));s.modalBasis=V;p=aero.structural_operators(s,2);
q=1e-4*(1:8).';v=1e-3*(8:-1:1).';
f=aero.evaluate_force(d.system,sec,d.data,2,V*q,V*v,o);
[fr,r]=aero.evaluate_force(s,sec,d.data,2,q,v,p);
verifyEqual(tc,fr,V.'*f,'RelTol',1e-11);
verifyEqual(tc,r.projectedPower,f.'*(V*v),'AbsTol',1e-9);
verifyLessThan(tc,norm(p.T*q-o.T*(V*q)),1e-14);
end

function testEightPointQuadraturePolynomialMoments(tc)
[x,w]=elements.gauss_rule(8);
for degree=0:15
    exact=(1+(-1)^degree)/(degree+1);
    verifyEqual(tc,sum(w.*x.^degree),exact,'AbsTol',2e-14);
end
end

function testFullBladeTipQuadratureWithinAerodynamicTable(tc)
d=tc.TestData;c=d.cfg;c.aerodynamics.gaussPoints=8;
s=aero.prepare_sections(d.system.model,c,d.data);
verifyTrue(tc,all(isfinite([s.chord;s.twist;s.thickness])));
verifyGreaterThan(tc,min(s.spanM),0);verifyLessThan(tc,max(s.spanM),100);
for b=1:3
    use=s.blade==b;verifyGreaterThan(tc,sum(s.weight(use)),100);
end
end
