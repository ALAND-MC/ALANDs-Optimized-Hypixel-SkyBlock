float GetDHSampleVisibility(vec2 coord, float linearZ0) {
    float linearZ = CalculateLinearDepth(texture2D(dhDepthTex, coord).r, dhNearPlane, dhFarPlane);
    float depthDiff = (dhFarPlane - dhNearPlane) * (linearZ0 - linearZ) * 0.9; // Positive if the sample is closer
    return clamp01(0.5 - depthDiff) + clamp01(0.25 * depthDiff - 0.5); // Much closer samples don't occlude
}

float DoAmbientOcclusionDH(float z0, float dither, float lightmap, vec3 worldNormal) {
    float linearZ0 = CalculateLinearDepth(z0, dhNearPlane, dhFarPlane);
    vec2 scale = vec2(0.8 / aspectRatio, 0.8) * gbufferProjection[1][1] / max(linearZ0 * dhFarPlane, 1.0);

    float ao = 0.0;
    for (int i = 0; i < 4; i++) {
        float radius = (float(i) + dither) * 0.25;
        vec2 offset = rotate(dither * tau + float(i) * 2.4) * vec2(radius, 0.0) * scale;
        ao += min1(GetDHSampleVisibility(texCoord + offset, linearZ0) + GetDHSampleVisibility(texCoord - offset, linearZ0));
    }

    float exponent = clamp(SSAO_I * 0.075 * (1.0 - lightmap), 0.0001, 3.0);
    ao = pow(max(smoothstep1(ao * 0.25), 0.0001), exponent);

    float distanceFactor = smoothstep(0.0, 0.3, linearZ0);
    float minOcclusion = 0.5 * (1.0 - distanceFactor); // Softer close to the camera
    ao = mix(minOcclusion, ao, ao);

    // Non grid aligned faces of complex models would otherwise turn way too dark
    if (infnorm(worldNormal) < 0.99) {
        ao = mix(1.0, ao, 0.35 * (1.0 + 0.7 * distanceFactor));
    }

    return ao;
}
