float wind_wave(vec2 p, float time_s) {
	vec2 direction=normalize(vec2(1.,.24+.22*sin(time_s*.085)));
	float phase=dot(p,direction)*.009-time_s*.96;
	float gust=smoothstep(.54,.96,sin(phase*.38+time_s*.07));
	return (.48+.44*gust)*sin(phase)+.18*sin(phase*1.64+.7);
}
