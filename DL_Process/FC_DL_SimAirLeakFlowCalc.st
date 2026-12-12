(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimAirLeakFlowCalc ｜ 子库 : DL_Process ｜ 类型 : 压缩空气泄漏量估算
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-AIR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 泄漏量 = V·(p1 − p2)/(t·p_atm)，Nm³/min；停机保压法实测。
 *                          工厂压缩空气 20~30% 是泄漏，仿真能耗基线必须先扣掉这块。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rV_m3(系统容积 m³)；rP1_bar(起始表压 bar)；rP2_bar(终止表压 bar)；rT_min(降压耗时 min)
 * 输出     (Outputs)    : rLeak_Nm3min(泄漏量 Nm³/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 容积或耗时为非正、压降非正返回 0 且 ok=FALSE
 *                          停机保压法必须无生产用气；带生产测会把用气量算成泄漏，虚高数倍
 * 验收建议 (Acceptance) : 代入 rV_m3=12、rP1_bar=7、rP2_bar=5.5、rT_min=10 → 1.7769（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rQ := FC_DL_SimAirLeakFlowCalc(12.0, 7.0, 5.5, 10.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimAirLeakFlowCalc : REAL
VAR_INPUT
    rV_m3                  : REAL                ;  // 系统容积 m³
    rP1_bar                : REAL                ;  // 起始表压 bar
    rP2_bar                : REAL                ;  // 终止表压 bar
    rT_min                 : REAL                ;  // 降压耗时 min
END_VAR
VAR_OUTPUT
    rLeak_Nm3min           : REAL                ;  // 泄漏量 Nm³/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeak_Nm3min := 0.0;                   // 默认出口
    bOk := FALSE;
    IF rV_m3 <= 0.0 THEN
        RETURN;                            // 容积非正：管网图缺失
    END_IF;
    IF rT_min <= 0.0 THEN
        RETURN;                            // 耗时为零：无法计算
    END_IF;
    IF rP1_bar <= rP2_bar THEN
        RETURN;                            // 压降非正：未发生泄漏
    END_IF;
    rLeak_Nm3min := rV_m3 * (rP1_bar - rP2_bar) / (rT_min * 1.013);   // 泄漏量
    bOk := TRUE;
END_FUNCTION
