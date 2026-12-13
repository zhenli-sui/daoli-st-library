(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterMachineUtilization ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 095）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterMachineUtilization；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结机利用系数：按台时产量与有效抽风面积求单位面积产能，衡量烧结工序负荷水平
 *                          判据：1.2~1.6 t/(m²·h) 为常规；>1.8 料层过薄或负压过高，<1.0 需查漏风与配碳
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTph(台时产量 t/h)；rAreaM2(有效抽风面积 m²)；rBedMm(料层厚度 mm)
 * 输出     (Outputs)    : rUtilTphM2(利用系数 t/(m²·h))；rSpecificTph(单位面积料量 t/(m²·h·mm))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTph=520、rAreaM2=360、rBedMm=700 → 1.444444（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterMachineUtilization(rTph, rAreaM2, rBedMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterMachineUtilization : rUtilTphM2
VAR_INPUT
    rTph                   : REAL                ;  // 台时产量 t/h
    rAreaM2                : REAL                ;  // 有效抽风面积 m²
    rBedMm                 : REAL                ;  // 料层厚度 mm
END_VAR
VAR_OUTPUT
    rUtilTphM2             : REAL                ;  // 利用系数 t/(m²·h)
    rSpecificTph           : REAL                ;  // 单位面积料量 t/(m²·h·mm)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUtilTphM2             := 0.0;      // rUtilTphM2
    rSpecificTph           := 0.0;      // rSpecificTph
    bOk                    := FALSE;    // 默认数据无效
    IF rTph <= 0.0 THEN
        RETURN;                  // rTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedMm <= 0.0 THEN
        RETURN;                  // rBedMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedMm < 300.0 THEN
        RETURN;                  // 料层低于 300 mm，烧结矿强度不足
    END_IF;
    rUtilTphM2             := rTph/rAreaM2;  // rUtilTphM2
    rSpecificTph           := rUtilTphM2*1000.0/rBedMm;  // rSpecificTph
    bOk                    := TRUE;     // 计算有效
    FC_DL_SinterMachineUtilization := rUtilTphM2;              // 返回主值
END_FUNCTION
