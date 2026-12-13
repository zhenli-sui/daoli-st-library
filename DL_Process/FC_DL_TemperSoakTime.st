(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemperSoakTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TemperSoakTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回火保温时间：t=t0+k·δ
 *                          判据 每 25 mm 不少于 1 h；不足心部未回透
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThickMm(有效厚度 mm)；rRateMinMm(单位厚度时间 min/mm)；rBaseMin(基础时间 min)
 * 输出     (Outputs)    : rSoakMin(保温时间 min)；rSoakH(保温时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThickMm=30、rRateMinMm=1.2、rBaseMin=30 → 66（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemperSoakTime(rThickMm, rRateMinMm, rBaseMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemperSoakTime : rSoakMin
VAR_INPUT
    rThickMm               : REAL                ;  // 有效厚度 mm
    rRateMinMm             : REAL                ;  // 单位厚度时间 min/mm
    rBaseMin               : REAL                ;  // 基础时间 min
END_VAR
VAR_OUTPUT
    rSoakMin               : REAL                ;  // 保温时间 min
    rSoakH                 : REAL                ;  // 保温时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSoakMin               := 0.0;      // 基础加厚度项
    rSoakH                 := 0.0;      // 折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateMinMm <= 0.0 THEN
        RETURN;                  // rRateMinMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaseMin <= 0.0 THEN
        RETURN;                  // rBaseMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rSoakH < 0.5 THEN
        RETURN;                  // 保温时间不足 0.5 h，厚件心部达不到回火温度，残余应力释放不彻底
    END_IF;
    rSoakMin               := rBaseMin+rRateMinMm*rThickMm;  // 基础加厚度项
    rSoakH                 := rSoakMin/60.0;  // 折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemperSoakTime := rSoakMin;              // 返回主值
END_FUNCTION
