# -*- coding: utf-8 -*-
"""R209 批 A1：从批 A 中筛出探针零命中的 21 件（其余 21 件撞名已弃）。"""
import sys
sys.path.insert(0, r"C:\Library\_tools")
import _r209_a as A

KEEP = set("""
FC_DL_SinterBedJpuIndex FC_DL_LadleNozzleDischargeRate FC_DL_ReheatFurnaceZoneHeatBalance
FC_DL_CokeDryQuenchingSteamRate FC_DL_RefractoryLiningHeatFlux FC_DL_EconomizerLmtdArea
FC_DL_SuperheaterDesuperheatSpray FC_DL_DryerDryAirRequirement FC_DL_TankThermalBreathingRate
FC_DL_JuiceConcentrationMassBalance FC_DL_FluidBedDryerFluidVelocity FC_DL_TabletPressHourlyOutput
FC_DL_SpotWeldCurrentDensity FC_DL_AssemblyThreadTorqueSet FC_DL_WaferEdgeExclusionRatio
FC_DL_SolderPasteDepositVolume FC_DL_DiffusionFurnaceThermalBudget FC_DL_ChilledWaterLoopHead
FC_DL_AhuCoilCoolingLoad FC_DL_RailCantDeficiency
""".split())

ITEMS = [x for x in A.ITEMS if x["n"] in KEEP]
MISS = KEEP - {x["n"] for x in ITEMS}
if MISS:
    print("缺失:", sorted(MISS))
print("保留 %d 件" % len(ITEMS))
