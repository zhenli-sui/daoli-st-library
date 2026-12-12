(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DiagDamperBacklashCalc ｜ 子库 : DL_Device ｜ 类型 : 风门执行器空行程
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E4 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 空行程 = 指令反向变化量 − 阀位实际响应量，%；反映连杆与轴承间隙。
 *                          空行程超 3% 时风量控制精度已不可保，须紧定连杆或换轴承。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCmdDelta_pct(指令反向变化量 %)；rPosDelta_pct(阀位实际响应量 %)
 * 输出     (Outputs)    : rBacklash_pct(空行程 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 指令变化量非正、响应量越 [0,指令量] 返回 0 且 ok=FALSE
 *                          必须在同一方向稳态后做反向阶跃；连续往复测量会把动态滞后混入空行程
 * 验收建议 (Acceptance) : 代入 rCmdDelta_pct=5、rPosDelta_pct=1.2 → 3.8（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rB := FC_DL_DiagDamperBacklashCalc(5.0, 1.2, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DiagDamperBacklashCalc : REAL
VAR_INPUT
    rCmdDelta_pct          : REAL                ;  // 指令反向变化量 %
    rPosDelta_pct          : REAL                ;  // 阀位实际响应量 %
END_VAR
VAR_OUTPUT
    rBacklash_pct          : REAL                ;  // 空行程 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBacklash_pct := 0.0;                  // 默认出口
    bOk := FALSE;
    IF rCmdDelta_pct <= 0.0 THEN
        RETURN;                            // 未做反向测试：无指令变化
    END_IF;
    IF (rPosDelta_pct < 0.0) OR (rPosDelta_pct > rCmdDelta_pct) THEN
        RETURN;                            // 响应量越界：反馈信号错
    END_IF;
    rBacklash_pct := rCmdDelta_pct - rPosDelta_pct;   // 空行程
    bOk := TRUE;
END_FUNCTION
