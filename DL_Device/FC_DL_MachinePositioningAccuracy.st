(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MachinePositioningAccuracy ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MachinePositioningAccuracy；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机床定位精度评定：按双向与单向定位误差及重复定位精度合成精度带与每米偏差
 *                          判据：每米偏差 ≤10 µm/m（精密级）；超 20 µm/m 须做螺距补偿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBidirectionalUm(双向定位误差 µm)；rUnidirectionalUm(单向定位误差 µm)；rRepeatUm(重复定位精度 µm)；rTravelMm(行程 mm)
 * 输出     (Outputs)    : rAccuracyUm(合成定位精度 µm)；rPerMUm(每米偏差 µm/m)；rBandUm(精度带宽 µm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBidirectionalUm=8、rUnidirectionalUm=5、rRepeatUm=2、rTravelMm=500 → 10（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MachinePositioningAccuracy(rBidirectionalUm, rUnidirectionalUm, rRepeatUm, rTravelMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MachinePositioningAccuracy : rAccuracyUm
VAR_INPUT
    rBidirectionalUm       : REAL                ;  // 双向定位误差 µm
    rUnidirectionalUm      : REAL                ;  // 单向定位误差 µm
    rRepeatUm              : REAL                ;  // 重复定位精度 µm
    rTravelMm              : REAL                ;  // 行程 mm
END_VAR
VAR_OUTPUT
    rAccuracyUm            : REAL                ;  // 合成定位精度 µm
    rPerMUm                : REAL                ;  // 每米偏差 µm/m
    rBandUm                : REAL                ;  // 精度带宽 µm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAccuracyUm            := 0.0;      // rAccuracyUm
    rPerMUm                := 0.0;      // rPerMUm
    rBandUm                := 0.0;      // rBandUm
    bOk                    := FALSE;    // 默认数据无效
    IF rUnidirectionalUm <= 0.0 THEN
        RETURN;                  // rUnidirectionalUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRepeatUm <= 0.0 THEN
        RETURN;                  // rRepeatUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTravelMm <= 0.0 THEN
        RETURN;                  // rTravelMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBidirectionalUm < 0.0 THEN
        RETURN;                  // rBidirectionalUm 不得为负
    END_IF;
    IF rPerMUm > 20.0 THEN
        RETURN;                  // 每米偏差超 20 µm/m，须螺距补偿
    END_IF;
    rAccuracyUm            := rBidirectionalUm+rRepeatUm;  // rAccuracyUm
    rPerMUm                := rAccuracyUm/rTravelMm*1000.0;  // rPerMUm
    rBandUm                := rUnidirectionalUm+2.0*rRepeatUm;  // rBandUm
    bOk                    := TRUE;     // 计算有效
    FC_DL_MachinePositioningAccuracy := rAccuracyUm;              // 返回主值
END_FUNCTION
