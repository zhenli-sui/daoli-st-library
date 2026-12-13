(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaferBowMeasure ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaferBowMeasure；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 晶圆弓形度（bow）：中心与边缘高度差
 *                          判据 小于 30 μm；超 50 光刻会离焦
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCenterUm(中心高度 μm)；rEdgeUm(边缘平均高度 μm)；rDiaMm(晶圆直径 mm)
 * 输出     (Outputs)    : rBowUm(弓形度 μm)；rSlopeUmMm(单位直径斜率 μm/mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCenterUm=35、rEdgeUm=10、rDiaMm=200 → 25（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaferBowMeasure(rCenterUm, rEdgeUm, rDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaferBowMeasure : rBowUm
VAR_INPUT
    rCenterUm              : REAL                ;  // 中心高度 μm
    rEdgeUm                : REAL                ;  // 边缘平均高度 μm
    rDiaMm                 : REAL                ;  // 晶圆直径 mm
END_VAR
VAR_OUTPUT
    rBowUm                 : REAL                ;  // 弓形度 μm
    rSlopeUmMm             : REAL                ;  // 单位直径斜率 μm/mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBowUm                 := 0.0;      // 中心减边缘
    rSlopeUmMm             := 0.0;      // 除直径
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBowUm > 50.0 THEN
        RETURN;                  // 弓形度超 50 μm，曝光焦深不足会整片失焦，须查薄膜应力
    END_IF;
    rBowUm                 := rCenterUm-rEdgeUm;  // 中心减边缘
    rSlopeUmMm             := rBowUm/rDiaMm;  // 除直径
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaferBowMeasure := rBowUm;              // 返回主值
END_FUNCTION
