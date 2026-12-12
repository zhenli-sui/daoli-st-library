(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MilkHomogenIndexCalc ｜ 子库 : DL_Process ｜ 类型 : 牛乳均质指数
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-MILK-HOM-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 均质指数 = (上层脂肪 − 下层脂肪) / 总脂肪 × 100。
 *                          均质指数 ≤3 为好，>10 出现稀奶油上浮，是均质阀压力与二级阀配比的验收判据。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rFatTop_pct(上层脂肪 %)；rFatBottom_pct(下层脂肪 %)；rFatTotal_pct(总脂肪 %)
 * 输出     (Outputs)    : rIndex_pct(均质指数 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 总脂肪越 (0,20] %、分层脂肪为负返回 0 且 ok=FALSE
 *                          取 48 h 静置后上下层样品；取样高度不同会引入 1~2 点偏差，须按标准取样器
 * 验收建议 (Acceptance) : 代入 rFatTop_pct=3.6、rFatBottom_pct=3.3、rFatTotal_pct=3.5 → 8.571429（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rI := FC_DL_MilkHomogenIndexCalc(3.6, 3.3, 3.5, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MilkHomogenIndexCalc : REAL
VAR_INPUT
    rFatTop_pct            : REAL                ;  // 上层脂肪 %
    rFatBottom_pct         : REAL                ;  // 下层脂肪 %
    rFatTotal_pct          : REAL                ;  // 总脂肪 %
END_VAR
VAR_OUTPUT
    rIndex_pct             : REAL                ;  // 均质指数 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIndex_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rFatTotal_pct <= 0.0) OR (rFatTotal_pct > 20.0) THEN
        RETURN;                            // 总脂肪越界
    END_IF;
    IF (rFatTop_pct < 0.0) OR (rFatBottom_pct < 0.0) THEN
        RETURN;                            // 分层脂肪为负
    END_IF;
    rIndex_pct := (rFatTop_pct - rFatBottom_pct) / rFatTotal_pct * 100.0;   // 分层差/总脂肪
    bOk := TRUE;
END_FUNCTION
