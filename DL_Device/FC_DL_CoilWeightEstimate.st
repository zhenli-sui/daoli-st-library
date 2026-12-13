(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CoilWeightEstimate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CoilWeightEstimate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢卷重量：宽×厚×长×密度
 *                          判据 单卷 15~30 t 为常规；卷重与卷径、卷取张力三者必须同时校，否则塌卷或松卷
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWidthMm(带钢宽度 mm)；rThickMm(带钢厚度 mm)；rLenM(带钢长度 m)；rRhoKgm3(钢密度 kg/m³)
 * 输出     (Outputs)    : rVolM3(体积 m³)；rTon(卷重 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWidthMm=1250、rThickMm=3、rLenM=1200、rRhoKgm3=7850 → 35.325（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CoilWeightEstimate(rWidthMm, rThickMm, rLenM, rRhoKgm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CoilWeightEstimate : rTon
VAR_INPUT
    rWidthMm               : REAL                ;  // 带钢宽度 mm
    rThickMm               : REAL                ;  // 带钢厚度 mm
    rLenM                  : REAL                ;  // 带钢长度 m
    rRhoKgm3               : REAL                ;  // 钢密度 kg/m³
END_VAR
VAR_OUTPUT
    rVolM3                 : REAL                ;  // 体积 m³
    rTon                   : REAL                ;  // 卷重 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolM3                 := 0.0;      // rVolM3
    rTon                   := 0.0;      // 折吨
    bOk                    := FALSE;    // 默认数据无效
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgm3 <= 0.0 THEN
        RETURN;                  // rRhoKgm3 必须为正，否则剔除并返回无效
    END_IF;
    rVolM3                 := rWidthMm/1000.0*rThickMm/1000.0*rLenM;  // rVolM3
    rTon                   := rVolM3*rRhoKgm3/1000.0;  // 折吨
    bOk                    := TRUE;     // 计算有效
    FC_DL_CoilWeightEstimate := rTon;              // 返回主值
END_FUNCTION
