package hxchart.core.tickinfo;

/**
 * Why a domain is being regenerated: a pan shifts the domain without changing
 * its span (the tick step is sticky state, taken from the tick info being
 * panned), while a zoom changes the span (the step is recomputed for it).
 */
enum DomainEvent {
	PanDomain;
	ZoomDomain;
}
