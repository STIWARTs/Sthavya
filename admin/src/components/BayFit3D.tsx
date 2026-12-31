import { useEffect, useState } from "react";
import { Canvas } from "@react-three/fiber";
import { OrbitControls } from "@react-three/drei";
import { VEHICLE_DIMENSIONS } from "../utils/bayFit";

function BoxCar({
  lengthM,
  widthM,
  heightM,
  verdict,
}: {
  lengthM: number;
  widthM: number;
  heightM: number;
  verdict: string;
}) {
  const bodyColor =
    verdict === "Does not fit"
      ? "#B42318"
      : verdict === "Tight"
        ? "#F5B301"
        : "#0F5F6E";
  const bodyH = heightM * 0.48;
  const cabinH = heightM * 0.42;

  return (
    <group position={[0, 0.04, 0]}>
      {/* Lower body */}
      <mesh position={[0, bodyH / 2, 0]} castShadow>
        <boxGeometry args={[lengthM, bodyH, widthM]} />
        <meshStandardMaterial color={bodyColor} roughness={0.5} />
      </mesh>
      {/* Cabin */}
      <mesh position={[-lengthM * 0.04, bodyH + cabinH / 2, 0]} castShadow>
        <boxGeometry args={[lengthM * 0.56, cabinH, widthM * 0.86]} />
        <meshStandardMaterial color="#102326" roughness={0.4} />
      </mesh>
    </group>
  );
}

function BayFloor({
  lengthM,
  widthM,
}: {
  lengthM: number;
  widthM: number;
}) {
  const lineThick = 0.08;
  return (
    <group>
      {/* Asphalt bay surface */}
      <mesh rotation={[-Math.PI / 2, 0, 0]} position={[0, 0, 0]} receiveShadow>
        <planeGeometry args={[lengthM, widthM]} />
        <meshStandardMaterial color="#2A3C40" roughness={0.9} />
      </mesh>

      {/* Painted parking bay lines (back, left, right) */}
      <mesh position={[-lengthM / 2 + lineThick / 2, 0.015, 0]}>
        <boxGeometry args={[lineThick, 0.02, widthM]} />
        <meshStandardMaterial color="#F5B301" />
      </mesh>
      <mesh position={[0, 0.015, -widthM / 2 + lineThick / 2]}>
        <boxGeometry args={[lengthM, 0.02, lineThick]} />
        <meshStandardMaterial color="#F5B301" />
      </mesh>
      <mesh position={[0, 0.015, widthM / 2 - lineThick / 2]}>
        <boxGeometry args={[lengthM, 0.02, lineThick]} />
        <meshStandardMaterial color="#F5B301" />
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
        <color attach="background" args={["#E9EFEF"]} />
        <ambientLight intensity={0.85} />
        <directionalLight position={[6, 10, 6]} intensity={0.9} />
        <BayFloor lengthM={lengthM} widthM={widthM} />
        <BoxCar
          lengthM={spec.lengthM}
          widthM={spec.widthM}
          heightM={spec.heightM}
          verdict={verdict}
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
