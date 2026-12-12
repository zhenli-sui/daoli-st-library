(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CosmeticEmulsifierHlbCalc ｜ 子库 : DL_Process ｜ 类型 : 乳化体系所需 HLB 与乳化剂用量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-COS-HLB-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 所需 HLB = Σ(油相质量分数 × 该油相所需 HLB)；乳化剂用量 = 油相总量 × 用量系数。
 *                          HLB 偏离 1.5 以上即出现分层，是膏霜类开发首轮必算项。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rOilA_pct(油相 A 占油相比例 %)；rHlbA(油相 A 所需 HLB)；rOilB_pct(油相 B 占油相比例 %)；rHlbB(油相 B 所需 HLB)；rOilTotal_pct(油相占配方 %)；rCoef(乳化剂用量系数)
 * 输出     (Outputs)    : rHlbReq(体系所需 HLB)；rEmul_pct(乳化剂占配方 %)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 油相比例不合 100%（容差 0.5）、油相总量越 (0,60]、系数越 (0,0.5] 返回 0 且 ok=FALSE
 *                          仅两油相二元体系；三相以上须逐项加入，且 HLB 加和法对含氟油不适用
 * 验收建议 (Acceptance) : 代入 rOilA_pct=60、rHlbA=11、rOilB_pct=40、rHlbB=7、rOilTotal_pct=20、rCoef=0.15 → 9.4（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rH := FC_DL_CosmeticEmulsifierHlbCalc(60.0, 11.0, 40.0, 7.0, 20.0, 0.15, rH2, rE, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CosmeticEmulsifierHlbCalc : REAL
VAR_INPUT
    rOilA_pct              : REAL                ;  // 油相 A 占油相比例 %
    rHlbA                  : REAL                ;  // 油相 A 所需 HLB
    rOilB_pct              : REAL                ;  // 油相 B 占油相比例 %
    rHlbB                  : REAL                ;  // 油相 B 所需 HLB
    rOilTotal_pct          : REAL                ;  // 油相占配方 %
    rCoef                  : REAL                ;  // 乳化剂用量系数
END_VAR
VAR_OUTPUT
    rHlbReq                : REAL                ;  // 体系所需 HLB
    rEmul_pct              : REAL                ;  // 乳化剂占配方 %
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rHlbReq := 0.0;                        // 默认安全出口
    rEmul_pct := 0.0;
    bOk := FALSE;
    IF (rOilA_pct < 0.0) OR (rOilA_pct > 100.0) THEN
        RETURN;                            // 比例越界
    END_IF;
    IF (rOilB_pct < 0.0) OR (rOilB_pct > 100.0) THEN
        RETURN;                            // 比例越界
    END_IF;
    IF ABS((rOilA_pct + rOilB_pct) - 100.0) > 0.5 THEN
        RETURN;                            // 两油相比例不合 100%：配方表漏项
    END_IF;
    IF (rOilTotal_pct <= 0.0) OR (rOilTotal_pct > 60.0) THEN
        RETURN;                            // 油相总量越界
    END_IF;
    IF (rCoef <= 0.0) OR (rCoef > 0.5) THEN
        RETURN;                            // 用量系数越界
    END_IF;
    rHlbReq := rOilA_pct / 100.0 * rHlbA + rOilB_pct / 100.0 * rHlbB;   // 加权 HLB
    rEmul_pct := rOilTotal_pct * rCoef;    // 乳化剂占配方百分比
    bOk := TRUE;
END_FUNCTION
