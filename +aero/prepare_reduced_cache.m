function cache=prepare_reduced_cache(s)
%PREPARE_REDUCED_CACHE Exact trigonometric products, with no azimuth averaging.
% For this rotor topology T(psi)*P(psi)=Q(psi)*T(0). Store every product
% of 1, sin(psi), 1-cos(psi), plus the explicit speed/acceleration terms.
if s.modalFrame~="corotating",error('aero:ReductionCache','Cache requires the transported frame.');end
Phi=s.T*s.modalBasis;W=s.W;E={Phi,W*Phi,W*W*Phi};
N=s.M-s.Mr;C=s.C-s.Cr;K=s.Ke-s.Kr;
cache=struct('E',{E},'N',{cell(3)},'C',{cell(3)},'K',{cell(3)});
for i=1:3
 for j=1:3
  cache.N{i,j}=E{i}.'*N*E{j};cache.C{i,j}=E{i}.'*C*E{j};cache.K{i,j}=E{i}.'*K*E{j};
 end
end
cache.Mr=Phi.'*s.Mr*Phi;cache.Cr=Phi.'*s.Cr*Phi;cache.Kr=Phi.'*s.Kr*Phi;
cache.G=Phi.'*s.G*Phi;cache.Spin=Phi.'*(s.Kspin+s.Kg)*Phi;cache.A=Phi.'*s.A*Phi;
cache.fspin=Phi.'*s.fspin;cache.bspin=Phi.'*s.bspin;
Gamma=repmat([eye(3);zeros(3)],s.ndof/6,1);QtGamma={Gamma,-W*Gamma,W*W*Gamma};
cache.Gamma=Gamma;cache.translation=cell(1,3);
for i=1:3,cache.translation{i}=E{i}.'*N*Gamma+Phi.'*s.Mr*QtGamma{i};end
cache.rotationRows=reshape(s.model.dofs.node(:,4:6).',[],1);
% Verify the geometric factorization before accepting this optimization.
for angle=[.37 1.19 2.83]
 ci=rigid.rotating_constraint_derivatives(s.model,s.model.rigidBodies,angle,0,struct());
 Q=speye(s.ndof)+sin(angle)*W+(1-cos(angle))*W*W;P=Q(s.independentFullDofs,s.independentFullDofs);
 err=norm(ci.T(:,s.free)*P-sparse(Q*s.T),'fro')/norm(s.T,'fro');
 if err>1e-12,error('aero:ReductionCache','Rotor topology does not factor: %.3g.',err);end
end
end
