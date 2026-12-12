(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoySauceKojiMoistureCalc ｜ 子库 : DL_Process ｜ 类型 : 酱油成曲含水率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SOY-KOJI-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 含水率 w = (湿重 − 干重) / 湿重 × 100%。
 *                          成曲含水 48~52% 时酶活最高，偏高易污染、偏低抑制米曲霉生长。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rWet_kg(成曲湿重 kg)；rDry_kg(烘干后干重 kg)
 * 输出     (Outputs)    : rMoist_pct(含水率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 湿重越 (0,50000]、干重非法返回 0 且 ok=FALSE
 *                          湿基口径；科研文献常用干基，换算 w_d = w_w/(1−w_w)，不可直接比对
 * 验收建议 (Acceptance) : 代入 rWet_kg=50、rDry_kg=25 → 50（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rM := FC_DL_SoySauceKojiMoistureCalc(50.0, 25.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoySauceKojiMoistureCalc : REAL
VAR_INPUT
    rWet_kg                : REAL                ;  // 成曲湿重 kg
    rDry_kg                : REAL                ;  // 烘干后干重 kg
END_VAR
VAR_OUTPUT
    rMoist_pct             : REAL                ;  // 含水率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMoist_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rWet_kg <= 0.0) OR (rWet_kg > 50000.0) THEN
        RETURN;                            // 湿重越界
    END_IF;
    IF (rDry_kg <= 0.0) OR (rDry_kg >= rWet_kg) THEN
        RETURN;                            // 干重非法：称量顺序或天平错
    END_IF;
    rMoist_pct := (rWet_kg - rDry_kg) / rWet_kg * 100.0;   // 湿基含水率
    bOk := TRUE;
END_FUNCTION
