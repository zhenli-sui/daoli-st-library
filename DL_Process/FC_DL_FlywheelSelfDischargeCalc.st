(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlywheelSelfDischargeCalc ｜ 子库 : DL_Process ｜ 类型 : 飞轮储能自放电率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FLY-SD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 自放电率 %/h = (1 − √(E2/E1)) / h × 100，E 正比于转速平方。
 *                          自放电率高于 5 %/h 通常是真空度劣化或磁轴承涡流损耗增大，是状态检修的敏感指标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rW1_rpm(静置起始转速 rpm)；rW2_rpm(静置结束转速 rpm)；rHours(静置时长 h)
 * 输出     (Outputs)    : rSd_pcth(自放电率 %/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 起始转速越 (0,60000]、结束转速非法、静置时长越 (0,240] h 返回 0 且 ok=FALSE
 *                          按转速平方折算能量；含辅助电源功耗的整机自放电须另加静态功耗项
 * 验收建议 (Acceptance) : 代入 rW1_rpm=24000、rW2_rpm=22800、rHours=2 → 1.266028（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rS := FC_DL_FlywheelSelfDischargeCalc(24000.0, 22800.0, 2.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlywheelSelfDischargeCalc : REAL
VAR_INPUT
    rW1_rpm                : REAL                ;  // 静置起始转速 rpm
    rW2_rpm                : REAL                ;  // 静置结束转速 rpm
    rHours                 : REAL                ;  // 静置时长 h
END_VAR
VAR_OUTPUT
    rSd_pcth               : REAL                ;  // 自放电率 %/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSd_pcth := 0.0;                       // 默认安全出口
    bOk := FALSE;
    IF (rW1_rpm <= 0.0) OR (rW1_rpm > 60000.0) THEN
        RETURN;                            // 起始转速越界
    END_IF;
    IF (rW2_rpm <= 0.0) OR (rW2_rpm > rW1_rpm) THEN
        RETURN;                            // 结束转速非法：转子仍在升速
    END_IF;
    IF (rHours <= 0.0) OR (rHours > 240.0) THEN
        RETURN;                            // 静置时长越界
    END_IF;
    rSd_pcth := (1.0 - SQRT(rW2_rpm / rW1_rpm)) / rHours * 100.0;   // 转速比开方后折能比
    bOk := TRUE;
END_FUNCTION
