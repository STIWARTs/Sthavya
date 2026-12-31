import { useEffect, useState } from "react";
import { Canvas } from "@react-three/fiber";
import { OrbitControls } from "@react-three/drei";
import { VEHICLE_DIMENSIONS } from "../utils/bayFit";

interface ScenePalette {
  primary: string;
  signal: string;
  danger: string;
  foreground: string;
  muted: string;
  border: string;
}

function readScenePalette(): ScenePalette {
  if (typeof document === "undefined") {
    return {
      primary: "currentColor",
      signal: "currentColor",
      danger: "currentColor",
      foreground: "currentColor",
      muted: "currentColor",
      border: "currentColor",
    };
  }
  const styles = getComputedStyle(document.documentElement);
  const pick = (name: string) => styles.getPropertyValue(name).trim() || "#888888";
  return {
    primary: pick("--primary"),
    signal: pick("--signal"),
    danger: pick("--danger"),
    foreground: pick("--foreground"),
    muted: pick("--muted"),
    border: pick("--border"),
  };
}

function useThemePalette(): ScenePalette {
  const [palette, setPalette] = useState<ScenePalette>(() => readScenePalette());

  useEffect(() => {
    if (typeof document === "undefined" || typeof MutationObserver === "undefined") {
      return;
    }
    const observer = new MutationObserver(() => {
      setPalette(readScenePalette());
    });
    observer.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ["data-theme", "class"],
    });
    return () => observer.disconnect();
  }, []);

  return palette;
}

function BoxCar({
  lengthM,
  widthM,
  heightM,
  verdict,
  palette,
}: {
  lengthM: number;
  widthM: number;
  heightM: number;
  verdict: string;
  palette: ScenePalette;
}) {
  const bodyColor =
    verdict === "Does not fit"
      ? palette.danger
      : verdict === "Tight"
        ? palette.signal
        : palette.primary;
  const bodyH = heightM * 0.48;
  const cabinH = heightM * 0.42;

  return (
    <group position={[0, 0.04, 0]}>
      <mesh position={[0, bodyH / 2, 0]} castShadow>
        <boxGeometry args={[lengthM, bodyH, widthM]} />
        <meshStandardMaterial color={bodyColor} roughness={0.5} />
      </mesh>
      <mesh position={[-lengthM * 0.04, bodyH + cabinH / 2, 0]} castShadow>
        <boxGeometry args={[lengthM * 0.56, cabinH, widthM * 0.86]} />
        <meshStandardMaterial color={palette.foreground} roughness={0.4} />
      </mesh>
    </group>
  );
}

function BayFloor({
  lengthM,
  widthM,
  palette,
}: {
  lengthM: number;
  widthM: number;
  palette: ScenePalette;
}) {
  const lineThick = 0.08;
  return (
    <group>
      <mesh rotation={[-Math.PI / 2, 0, 0]} position={[0, 0, 0]} receiveShadow>
        <planeGeometry args={[lengthM, widthM]} />
        <meshStandardMaterial color={palette.border} roughness={0.9} />
      </mesh>

      <mesh position={[-lengthM / 2 + lineThick / 2, 0.015, 0]}>
        <boxGeometry args={[lineThick, 0.02, widthM]} />
        <meshStandardMaterial color={palette.signal} />
      </mesh>
      <mesh position={[0, 0.015, -widthM / 2 + lineThick / 2]}>
        <boxGeometry args={[lengthM, 0.02, lineThick]} />
        <meshStandardMaterial color={palette.signal} />
      </mesh>
      <mesh position={[0, 0.015, widthM / 2 - lineThick / 2]}>
        <boxGeometry args={[lengthM, 0.02, lineThick]} />
        <meshStandardMaterial color={palette.signal} />
      </mesh>
    </group>
  );
}

export default function BayFit3D({
  lengthM,
  widthM,
  vehicleKey,
  verdict,
  onFallback,
}: {
  lengthM: number;
  widthM: number;
  vehicleKey: string;
  verdict: string;
  onFallback: () => void;
}) {
  const [webglFailed, setWebglFailed] = useState(false);
  const palette = useThemePalette();
  const spec = VEHICLE_DIMENSIONS[vehicleKey] ?? VEHICLE_DIMENSIONS.SEDAN;

  useEffect(() => {
    if (webglFailed) onFallback();
  }, [webglFailed, onFallback]);

  if (webglFailed) {
    return null;
  }

  return (
    <div className="h-[220px] w-full overflow-hidden rounded-[8px] border border-border bg-muted">
      <Canvas
        frameloop="demand"
        camera={{
          position: [lengthM * 0.9, Math.max(lengthM, widthM) * 0.85, widthM * 1.4],
          fov: 42,
        }}
        onCreated={({ gl }) => {
          const canvas = gl.domElement;
          const onLost = (e: Event) => {
            e.preventDefault();
            setWebglFailed(true);
          };
          canvas.addEventListener("webglcontextlost", onLost, false);
        }}
      >
        <color attach="background" args={[palette.muted]} />
        <ambientLight intensity={0.85} />
        <directionalLight position={[6, 10, 6]} intensity={0.9} />
        <BayFloor lengthM={lengthM} widthM={widthM} palette={palette} />
        <BoxCar
          lengthM={spec.lengthM}
          widthM={spec.widthM}
          heightM={spec.heightM}
          verdict={verdict}
          palette={palette}
        />
        <OrbitControls
          enablePan={false}
          enableDamping
          minPolarAngle={0.25}
          maxPolarAngle={Math.PI / 2.2}
          minDistance={3}
          maxDistance={16}
        />
      </Canvas>
    </div>
  );
}
