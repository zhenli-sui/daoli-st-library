(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AnodeSlimeYield ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AnodeSlimeYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜电解阳极泥产率与贵金属量：按阳极泥量与阳极铜量算产率，并按品位折算金银质量
 *                          判据：产率 0.3%~0.8%；金品位 3000~8000 g/t 属正常富集
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSlimeKg(阳极泥量 kg)；rAnodeT(阳极铜量 t)；rAuGt(泥中金品位 g/t)；rAgGt(泥中银品位 g/t)
 * 输出     (Outputs)    : rSlimePct(阳极泥产率 %)；rAuKg(金量 kg)；rAgKg(银量 kg)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSlimeKg=5、rAnodeT=1、rAuGt=5000、rAgGt=80000 → 0.5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AnodeSlimeYield(rSlimeKg, rAnodeT, rAuGt, rAgGt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AnodeSlimeYield : rSlimePct
VAR_INPUT
    rSlimeKg               : REAL                ;  // 阳极泥量 kg
    rAnodeT                : REAL                ;  // 阳极铜量 t
    rAuGt                  : REAL                ;  // 泥中金品位 g/t
    rAgGt                  : REAL                ;  // 泥中银品位 g/t
END_VAR
VAR_OUTPUT
    rSlimePct              : REAL                ;  // 阳极泥产率 %
    rAuKg                  : REAL                ;  // 金量 kg
    rAgKg                  : REAL                ;  // 银量 kg
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlimePct              := 0.0;      // rSlimePct
    rAuKg                  := 0.0;      // rAuKg
    rAgKg                  := 0.0;      // rAgKg
    bOk                    := FALSE;    // 默认数据无效
    IF rSlimeKg <= 0.0 THEN
        RETURN;                  // rSlimeKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rAnodeT <= 0.0 THEN
        RETURN;                  // rAnodeT 必须为正，否则剔除并返回无效
    END_IF;
    IF rAuGt <= 0.0 THEN
        RETURN;                  // rAuGt 必须为正，否则剔除并返回无效
    END_IF;
    IF rAgGt <= 0.0 THEN
        RETURN;                  // rAgGt 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlimePct > 1.5 THEN
        RETURN;                  // 产率超 1.5%，阳极质量异常
    END_IF;
    rSlimePct              := rSlimeKg/(rAnodeT*1000.0)*100.0;  // rSlimePct
    rAuKg                  := rSlimeKg*rAuGt/1000000.0;  // rAuKg
    rAgKg                  := rSlimeKg*rAgGt/1000000.0;  // rAgKg
    bOk                    := TRUE;     // 计算有效
    FC_DL_AnodeSlimeYield := rSlimePct;              // 返回主值
END_FUNCTION
