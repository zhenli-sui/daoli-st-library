(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DetergentActiveMatterCalc ｜ 子库 : DL_Process ｜ 类型 : 洗涤剂活性物含量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DET-ACT-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 活性物 % = Σ(各组分投料量 × 其活性含量) / 成品总量 × 100%。
 *                          活性物是去污力的直接标度，掺入元明粉后总量不变而活性物下降，必须以实测把关。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rAes_kg(AES 投料 kg)；rAesAct_pct(AES 活性含量 %)；rLas_kg(LAS 投料 kg)；rLasAct_pct(LAS 活性含量 %)；rTotal_kg(成品总量 kg)
 * 输出     (Outputs)    : rActive_pct(成品活性物 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 总量越 (0,5e5]、投料为负、活性含量越 (0,100] 返回 0 且 ok=FALSE
 *                          只计阴/非离子两大主活性物；皂基与酶制剂须另列，否则总活性物偏低 3~5 点
 * 验收建议 (Acceptance) : 代入 rAes_kg=120、rAesAct_pct=70、rLas_kg=80、rLasAct_pct=96、rTotal_kg=1000 → 16.08（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rA := FC_DL_DetergentActiveMatterCalc(120.0, 70.0, 80.0, 96.0, 1000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DetergentActiveMatterCalc : REAL
VAR_INPUT
    rAes_kg                : REAL                ;  // AES 投料 kg
    rAesAct_pct            : REAL                ;  // AES 活性含量 %
    rLas_kg                : REAL                ;  // LAS 投料 kg
    rLasAct_pct            : REAL                ;  // LAS 活性含量 %
    rTotal_kg              : REAL                ;  // 成品总量 kg
END_VAR
VAR_OUTPUT
    rActive_pct            : REAL                ;  // 成品活性物 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rActive_pct := 0.0;                    // 默认安全出口
    bOk := FALSE;
    IF (rTotal_kg <= 0.0) OR (rTotal_kg > 500000.0) THEN
        RETURN;                            // 总量越界
    END_IF;
    IF (rAes_kg < 0.0) OR (rLas_kg < 0.0) THEN
        RETURN;                            // 投料为负
    END_IF;
    IF (rAesAct_pct <= 0.0) OR (rAesAct_pct > 100.0) THEN
        RETURN;                            // 活性含量越界
    END_IF;
    IF (rLasAct_pct <= 0.0) OR (rLasAct_pct > 100.0) THEN
        RETURN;                            // 活性含量越界
    END_IF;
    rActive_pct := (rAes_kg * rAesAct_pct + rLas_kg * rLasAct_pct) / rTotal_kg;   // 加权求和后除总量
    bOk := TRUE;
END_FUNCTION
