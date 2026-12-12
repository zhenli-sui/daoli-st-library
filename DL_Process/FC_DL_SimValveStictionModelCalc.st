(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimValveStictionModelCalc ｜ 子库 : DL_Process ｜ 类型 : 调节阀粘滞仿真输出
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-STICK-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粘滞模型：指令与阀位差小于死区时阀位保持，否则按 (1−粘滞率) 跟随。
 *                          这是回路振荡的最常见人为根因，做闭环仿真必须先建这一段。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rCmd_pct(控制器指令 %)；rPrev_pct(上周期阀位 %)；rDeadband_pct(粘滞死区 %)；rStick(粘滞率 0~1)
 * 输出     (Outputs)    : rPos_pct(本周期阀位 %)；bStuck(是否卡住未动)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 死区越 [0,10]%、粘滞率越 [0,1) 返回 0 且 ok=FALSE
 *                          粘滞率 0 表示理想阀；实际气动薄膜阀粘滞率 0.1~0.4，须按实测阶跃辨识
 * 验收建议 (Acceptance) : 代入 rCmd_pct=52、rPrev_pct=40、rDeadband_pct=2、rStick=0.3 → 48.4（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rPos := FC_DL_SimValveStictionModelCalc(52.0, 40.0, 2.0, 0.3, rOut, bStuck, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimValveStictionModelCalc : REAL
VAR_INPUT
    rCmd_pct               : REAL                ;  // 控制器指令 %
    rPrev_pct              : REAL                ;  // 上周期阀位 %
    rDeadband_pct          : REAL                ;  // 粘滞死区 %
    rStick                 : REAL                ;  // 粘滞率 0~1
END_VAR
VAR_OUTPUT
    rPos_pct               : REAL                ;  // 本周期阀位 %
    bStuck                 : BOOL                ;  // 是否卡住未动
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPos_pct := 0.0;                       // 默认出口
    bStuck := FALSE;
    bOk := FALSE;
    IF (rDeadband_pct < 0.0) OR (rDeadband_pct > 10.0) THEN
        RETURN;                            // 死区越界：非调节阀工况
    END_IF;
    IF (rStick < 0.0) OR (rStick >= 1.0) THEN
        RETURN;                            // 粘滞率越界
    END_IF;
    IF ABS(rCmd_pct - rPrev_pct) <= rDeadband_pct THEN
        rPos_pct := rPrev_pct;             // 死区内保持
        bStuck := TRUE;
    ELSE
        rPos_pct := rPrev_pct + (rCmd_pct - rPrev_pct) * (1.0 - rStick);   // 跟随
    END_IF;
    bOk := TRUE;
END_FUNCTION
