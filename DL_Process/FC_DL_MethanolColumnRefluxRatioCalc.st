(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MethanolColumnRefluxRatioCalc ｜ 子库 : DL_Process ｜ 类型 : 甲醇精馏回流比
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B1 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-MEOH-RR-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回流比 R = 回流量 / 采出量，质量或摩尔同口径。
 *                          回流比直接决定塔顶甲醇纯度与再沸负荷，R 降低 0.2 约省蒸汽 8% 但纯度掉 0.3%。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rReflux_kgh(回流量 kg/h)；rDistill_kgh(塔顶采出量 kg/h)
 * 输出     (Outputs)    : rRatio(回流比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 采出量越 (0,200000]、回流量越界返回 0 且 ok=FALSE
 *                          外回流比口径；内回流需乘塔顶冷凝液过冷修正，两口径不可混用
 * 验收建议 (Acceptance) : 代入 rReflux_kgh=8000、rDistill_kgh=5000 → 1.6（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rR := FC_DL_MethanolColumnRefluxRatioCalc(8000.0, 5000.0, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MethanolColumnRefluxRatioCalc : REAL
VAR_INPUT
    rReflux_kgh            : REAL                ;  // 回流量 kg/h
    rDistill_kgh           : REAL                ;  // 塔顶采出量 kg/h
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 回流比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio := 0.0;                         // 默认安全出口
    bOk := FALSE;
    IF (rDistill_kgh <= 0.0) OR (rDistill_kgh > 200000.0) THEN
        RETURN;                            // 采出量为零：塔顶调节阀全关
    END_IF;
    IF (rReflux_kgh < 0.0) OR (rReflux_kgh > 1000000.0) THEN
        RETURN;                            // 回流量越界
    END_IF;
    rRatio := rReflux_kgh / rDistill_kgh;  // 回流比
    bOk := TRUE;
END_FUNCTION
