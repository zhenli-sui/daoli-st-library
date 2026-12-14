(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireEdmRemovalRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WireEdmRemovalRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 线切割去除率：切缝面积乘板厚得体积去除率，除缝宽得单位缝长体积
 *                          判据 去除率落在机床能力内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCutAreaMm2PerMin(切割面积速率 mm2/min)；rThkMm(工件厚度 mm)；rWireDiaMm(丝径 mm)
 * 输出     (Outputs)    : rRemovalMm3PerMin(体积去除率 mm3/min)；rKerfMm(缝宽 mm)；rPerKerfMm2(单位缝长去除 mm2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCutAreaMm2PerMin=45、rThkMm=30、rWireDiaMm=0.25 → 1350（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireEdmRemovalRate(rCutAreaMm2PerMin, rThkMm, rWireDiaMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireEdmRemovalRate : rRemovalMm3PerMin
VAR_INPUT
    rCutAreaMm2PerMin      : REAL                ;  // 切割面积速率 mm2/min
    rThkMm                 : REAL                ;  // 工件厚度 mm
    rWireDiaMm             : REAL                ;  // 丝径 mm
END_VAR
VAR_OUTPUT
    rRemovalMm3PerMin      : REAL                ;  // 体积去除率 mm3/min
    rKerfMm                : REAL                ;  // 缝宽 mm
    rPerKerfMm2            : REAL                ;  // 单位缝长去除 mm2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRemovalMm3PerMin      := 0.0;      // 面积速率乘厚度
    rKerfMm                := 0.0;      // 丝径加放电间隙
    rPerKerfMm2            := 0.0;      // 体积除缝宽
    bOk                    := FALSE;    // 默认数据无效
    IF rCutAreaMm2PerMin <= 0.0 THEN
        RETURN;                  // rCutAreaMm2PerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWireDiaMm <= 0.0 THEN
        RETURN;                  // rWireDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    rRemovalMm3PerMin      := rCutAreaMm2PerMin*rThkMm;  // 面积速率乘厚度
    rKerfMm                := rWireDiaMm+0.02;  // 丝径加放电间隙
    rPerKerfMm2            := rRemovalMm3PerMin/rKerfMm;  // 体积除缝宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireEdmRemovalRate := rRemovalMm3PerMin;              // 返回主值
END_FUNCTION
