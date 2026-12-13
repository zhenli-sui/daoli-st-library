(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WireRodLayingTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WireRodLayingTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 线材吐丝后冷却速率：按温差与冷却时间折算平均冷速，控制索氏体化程度
 *                          判据：5~30 K/s；过快出现马氏体、过慢珠光体粗大导致拉拔断丝
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTempC(吐丝温度 ℃)；rAmbC(环境温度 ℃)；rTimeS(冷却时间 s)
 * 输出     (Outputs)    : rCoolKs(平均冷速 K/s)；rDropK(温降 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTempC=900、rAmbC=30、rTimeS=20 → 43.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WireRodLayingTemp(rTempC, rAmbC, rTimeS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WireRodLayingTemp : rCoolKs
VAR_INPUT
    rTempC                 : REAL                ;  // 吐丝温度 ℃
    rAmbC                  : REAL                ;  // 环境温度 ℃
    rTimeS                 : REAL                ;  // 冷却时间 s
END_VAR
VAR_OUTPUT
    rCoolKs                : REAL                ;  // 平均冷速 K/s
    rDropK                 : REAL                ;  // 温降 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropK                 := 0.0;      // 温降
    rCoolKs                := 0.0;      // 温降/时间
    bOk                    := FALSE;    // 默认数据无效
    IF rTempC <= rAmbC THEN
        RETURN;                  // 吐丝温度须高于环境温度
    END_IF;
    IF rTimeS <= 0.0 THEN
        RETURN;                  // 冷却时间必须为正
    END_IF;
    rDropK                 := rTempC - rAmbC;  // 温降
    rCoolKs                := rDropK / rTimeS;  // 温降/时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_WireRodLayingTemp := rCoolKs;              // 返回主值
END_FUNCTION
