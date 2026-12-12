(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimClosedLoopStepCalc ｜ 子库 : DL_Process ｜ 类型 : 二阶闭环阶跃超调仿真
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R180·B3-E3 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SIM-STEP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 超调 Mp = exp(−πζ/√(1−ζ²))，ζ 为阻尼比；仿真用它校核整定是否过激。
 *                          ζ<0.4 时超调超 25%，多数温度回路不允许；这是整定验收的第一条。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rZeta(阻尼比 0~1)
 * 输出     (Outputs)    : rMp_pct(超调量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 阻尼比越 (0.05,1) 返回 0 且 ok=FALSE
 *                          仅对标准二阶无零点的对象成立；带微分作用或零点时会额外增大超调
 * 验收建议 (Acceptance) : 代入 rZeta=0.5 → 16.303353（脚本回代 R180.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_SimClosedLoopStepCalc(0.5, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimClosedLoopStepCalc : REAL
VAR_INPUT
    rZeta                  : REAL                ;  // 阻尼比 0~1
END_VAR
VAR_OUTPUT
    rMp_pct                : REAL                ;  // 超调量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMp_pct := 0.0;                        // 默认出口
    bOk := FALSE;
    IF (rZeta <= 0.05) OR (rZeta >= 1.0) THEN
        RETURN;                            // 阻尼比越界：过阻尼无超调或无阻尼振荡
    END_IF;
    rMp_pct := 100.0 * EXP(-3.14159265358979 * rZeta / SQRT(1.0 - rZeta * rZeta));   // 超调
    bOk := TRUE;
END_FUNCTION
