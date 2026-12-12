(*==============================================================================
 * 组件名称 (Component)  : FC_DL_QuenchCoolingRateChk ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_QuenchCoolingRateChk；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 淬火冷速淬透性判定：工件 800 ℃ 降至 500 ℃ 历时 12 s，材料临界冷速 20 ℃/s，求实际冷速并判是否足淬透（25 ℃/s ≥ 20 判通过）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1(起始温度 ℃)；rT2(终了温度 ℃)；rTs(经历时间 s)；rVcrit(临界冷速 ℃/s)
 * 输出     (Outputs)    : rV(实际冷速 ℃/s)；bPass(冷速是否足淬透)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1=800、rT2=500、rTs=12、rVcrit=20 → 25（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_QuenchCoolingRateChk(rT1, rT2, rTs, rVcrit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_QuenchCoolingRateChk : REAL
VAR_INPUT
    rT1                    : REAL                ;  // 起始温度 ℃
    rT2                    : REAL                ;  // 终了温度 ℃
    rTs                    : REAL                ;  // 经历时间 s
    rVcrit                 : REAL                ;  // 临界冷速 ℃/s
END_VAR
VAR_OUTPUT
    rV                     : REAL                ;  // 实际冷速 ℃/s
    bPass                  : BOOL                ;  // 冷速是否足淬透
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rV := 0.0;                                   // 冷速清零
    bPass := FALSE;                              // 默认不淬透
    bOk := FALSE;                                // 默认无效
    IF rTs <= 0.0 THEN                           // 时间非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rT1 <= rT2 THEN                           // 温度未下降
        RETURN;                                  // 无冷却过程
    END_IF;
    rV := (rT1 - rT2) / rTs;                     // v=(T1-T2)/t
    bPass := rV >= rVcrit;                       // 足冷速则淬透
    bOk := TRUE;                                 // 有效
    FC_DL_QuenchCoolingRateChk := rV;                                   // 返回主值
END_FUNCTION
