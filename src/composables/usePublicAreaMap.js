import { onBeforeUnmount, onMounted, ref } from 'vue';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
export function usePublicAreaMap(element, options = {}) {
    const loading = ref(true);
    const error = ref('');
    let map = null;
    let invalidateTimer = 0;
    async function loadLayer(path) {
        const response = await fetch(`${import.meta.env.BASE_URL}${path}`);
        if (!response.ok)
            throw new Error(`Could not load a public map layer (${response.status}).`);
        return response.json();
    }
    onMounted(() => {
        if (!element.value) {
            loading.value = false;
            error.value = 'The public map could not be initialized.';
            return;
        }
        const interactive = options.interactive ?? true;
        map = L.map(element.value, {
            zoomControl: false,
            scrollWheelZoom: false,
            dragging: interactive,
            touchZoom: interactive,
            doubleClickZoom: interactive,
            boxZoom: interactive,
            keyboard: interactive,
            attributionControl: true,
        });
        L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
            attribution: '&copy; OpenStreetMap contributors',
            maxZoom: 19,
        }).addTo(map);
        void Promise.all([
            loadLayer('gis/boundaries/san-juan-boundary.geojson'),
            loadLayer('gis/roads/san-juan-roads.geojson'),
        ]).then(([boundary, roads]) => {
            if (!map)
                return;
            L.geoJSON(roads, {
                style: { color: '#b85632', weight: 2, opacity: 0.8 },
            }).addTo(map);
            const boundaryLayer = L.geoJSON(boundary, {
                style: { color: '#8f2638', weight: 3, fillColor: '#c84b42', fillOpacity: 0.13 },
            }).addTo(map);
            const bounds = boundaryLayer.getBounds();
            if (bounds.isValid())
                map.fitBounds(bounds, { padding: [24, 24] });
        }).catch((mapError) => {
            error.value = mapError instanceof Error ? mapError.message : 'The public geographic layers could not be loaded.';
        }).finally(() => {
            loading.value = false;
            invalidateTimer = window.setTimeout(() => map?.invalidateSize(), 0);
        });
    });
    onBeforeUnmount(() => {
        window.clearTimeout(invalidateTimer);
        map?.remove();
        map = null;
    });
    return { loading, error };
}
