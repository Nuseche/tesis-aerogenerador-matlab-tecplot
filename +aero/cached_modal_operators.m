function op=cached_modal_operators(s,time,needFull)
%CACHED_MODAL_OPERATORS Evaluate the exact retained trigonometric products.
c=s.reducedCache;motion=aero.rotor_motion(time,s.cfg);psi=motion.azimuth;w=motion.omega;alpha=motion.alpha;
g=[1 sin(psi) 1-cos(psi)];gd=[0 cos(psi) sin(psi)];gdd=[0 -sin(psi) cos(psi)];
M=c.Mr;D=c.Cr+w*c.G;K=c.Kr+w*w*c.Spin+alpha*c.A;
for i=1:3
 for j=1:3
  M=M+g(i)*g(j)*c.N{i,j};
  D=D+g(i)*g(j)*c.C{i,j}+2*w*g(i)*gd(j)*c.N{i,j};
  K=K+g(i)*g(j)*c.K{i,j}+w*g(i)*gd(j)*c.C{i,j}+g(i)*(w*w*gdd(j)+alpha*gd(j))*c.N{i,j};
 end
end
T=c.E{1}+g(2)*c.E{2}+g(3)*c.E{3};Td=w*(gd(2)*c.E{2}+gd(3)*c.E{3});
Tdd=(w*w*gdd(2)+alpha*gd(2))*c.E{2}+(w*w*gdd(3)+alpha*gd(3))*c.E{3};
Q=speye(s.ndof)+g(2)*s.W+g(3)*(s.W*s.W);
ground=aero.base_motion(time,s.cfg);gravity=zeros(3,1);if s.cfg.gravity.enabled,gravity=s.cfg.gravity.vector(:);end
force=w*w*c.fspin-alpha*c.bspin;
for i=1:3,force=force+g(i)*c.translation{i}*(gravity-ground.acceleration);end
op=struct('M',M,'D',D,'K',K,'baseForce',force,'T',T,'Tdot',Td,'Tddot',Tdd, ...
 'Q',Q,'motion',motion,'ground',ground,'Gamma',c.Gamma,'rotationMap',T(c.rotationRows,:));
if needFull
 physical=rmfield(s,{'reducedCache','modalBasis'});full=aero.structural_operators(physical,time);
 for name=["Mfull" "Dfull" "Kfull" "fullBaseForce" "nominalForce"]
  op.(name)=full.(name);
 end
end
end
