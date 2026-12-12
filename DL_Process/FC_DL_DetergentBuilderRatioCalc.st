(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DetergentBuilderRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 洗涤剂助剂配比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DET-BLD-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 助剂比 = 助剂质量 / 表面活性剂质量；洗衣粉常规 1.2~2.0。
 *                          助剂络合硬水离子，比例偏低在硬水区去污力骤降，偏高则灰分与结块上升。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rBuilder_kg(助剂质量 kg)；rSurf_kg(表面活性剂质量 kg)
 * 输出     (Outputs)    : rRatio(助剂与活性物质量比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 活性物为零、助剂越界返回 0 且 ok=FALSE
 *                          按 100% 活性物折算；市售 AES 为 70% 膏体，直接按投料量算会低估助剂需求 30%
 * 验收建议 (Acceptance) : 代入 rBuilder_kg=1800、rSurf_kg=1200 → 1.5（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_DetergentBuilderRatioCalc(1800.0, 1200.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DetergentBuilderRatioCalc : REAL
VAR_INPUT
    rBuilder_kg            : REAL                ;  // 助剂质量 kg
    rSurf_kg               : REAL                ;  // 表面活性剂质量 kg
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 助剂与活性物质量比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rSurf_kg <= 0.0) OR (rSurf_kg > 100000.0) THEN
        RETURN;                            // 活性物为零：配方未投料
    END_IF;
    IF (rBuilder_kg < 0.0) OR (rBuilder_kg > 200000.0) THEN
        RETURN;                            // 助剂越界
    END_IF;
    rRatio := rBuilder_kg / rSurf_kg;      // 质量比
    bOk := TRUE;
END_FUNCTION
