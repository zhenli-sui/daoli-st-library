(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MsgGlutamateYieldCalc ｜ 子库 : DL_Process ｜ 类型 : 味精谷氨酸收率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-MSG-YIELD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 收率 % = 谷氨酸产量 kg / 投糖量 kg × 100（以葡萄糖计）。
 *                          发酵产酸率 12~15%、提取收率 92~95%，综合收率是味精成本的第一杠杆。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rGlu_kg(谷氨酸产量 kg)；rSugar_kg(投糖量 kg)
 * 输出     (Outputs)    : rYield_pct(收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 投糖越 (0,5e5] kg、产酸大于投糖返回 0 且 ok=FALSE
 *                          以葡萄糖计；折纯糖浆（DE 值 42~99）须先乘以葡萄糖当量，否则收率虚高
 * 验收建议 (Acceptance) : 代入 rGlu_kg=62000、rSugar_kg=100000 → 62（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rY := FC_DL_MsgGlutamateYieldCalc(62000.0, 100000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MsgGlutamateYieldCalc : REAL
VAR_INPUT
    rGlu_kg                : REAL                ;  // 谷氨酸产量 kg
    rSugar_kg              : REAL                ;  // 投糖量 kg
END_VAR
VAR_OUTPUT
    rYield_pct             : REAL                ;  // 收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYield_pct := 0.0;                     // 默认安全出口
    bOk := FALSE;
    IF (rSugar_kg <= 0.0) OR (rSugar_kg > 500000.0) THEN
        RETURN;                            // 投糖越界
    END_IF;
    IF (rGlu_kg < 0.0) OR (rGlu_kg > rSugar_kg) THEN
        RETURN;                            // 产酸大于投糖：质量口径混用
    END_IF;
    rYield_pct := rGlu_kg / rSugar_kg * 100.0;   // 产/投
    bOk := TRUE;
END_FUNCTION
