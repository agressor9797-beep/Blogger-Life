// Blend with the original lit surface in linear space. Keep the existing
// shadow maps, UV detail and material-specific highlights in one draw.
export function illustration(material, name) {
  const kind = name.replace(/\d+$/, '')
  if (!['skin', 'eyes', 'hair', 'top', 'pants', 'shoe'].includes(kind)) return
  const amount = (material.userData.illustration = { value: 0 })
  const compile = material.onBeforeCompile
  const key = material.customProgramCacheKey()
  material.customProgramCacheKey = () => key + '-illustration-' + kind
  material.onBeforeCompile = function (shader, renderer) {
    compile.call(this, shader, renderer)
    shader.uniforms.illustration = amount
    shader.fragmentShader =
      'uniform float illustration;\n' + shader.fragmentShader
    if (kind === 'eyes') {
      shader.fragmentShader = shader.fragmentShader.replace(
        'float radial=length(q);',
        'float radial=length(q)*(1.-.145*illustration);',
      )
      return
    }
    const skin = kind === 'skin',
      hair = kind === 'hair'
    if (skin) {
      // Reduce photographic contrast before applying makeup and freckles.
      shader.fragmentShader = shader.fragmentShader.replace(
        '#include <map_fragment>',
        `
        #include <map_fragment>
        vec3 baseTone=diffuse*vec3(.86,.64,.56);
        diffuseColor.rgb=mix(diffuseColor.rgb,baseTone,illustration*.36);
      `,
      )
    }
    shader.fragmentShader = shader.fragmentShader.replace(
      '#include <output_fragment>',
      `
      if(illustration>0.){
      vec3 softN=normalize(mix(normal,normalize(vNormal),${skin ? '.85' : '.45'}));
      float keyDot=dot(softN,normalize(vec3(-.44,.55,.72)));
      float lit=smoothstep(.04,.40,keyDot);
      float edgeInk=1.-smoothstep(.06,.32,abs(softN.z));
      float backLight=smoothstep(.25,.91,dot(softN,normalize(vec3(.82,.55,-.16))));
      vec3 tintShade=${skin ? 'vec3(.76,.49,.49)' : 'vec3(.45,.43,.55)'};
      vec3 paint=diffuseColor.rgb*mix(tintShade,vec3(1.13,1.04,.97),lit);
      paint+=diffuseColor.rgb*.14*smoothstep(.66,.95,keyDot);
      paint+=totalSpecular*${skin ? '.20' : '.78'};
      paint+=vec3(.09,.10,.13)*backLight;
      ${
        hair
          ? `float ribbon=1.-smoothstep(.01,.21,abs(softN.y-.46));
      paint+=vec3(.085,.075,.09)*ribbon*smoothstep(.12,.75,softN.z);`
          : ''
      }
      paint=mix(paint,outgoingLight,${skin ? '.23' : '.44'});
      outgoingLight=mix(outgoingLight,paint*(1.-edgeInk*.46),illustration);
      }
      #include <output_fragment>
    `,
    )
  }
}
