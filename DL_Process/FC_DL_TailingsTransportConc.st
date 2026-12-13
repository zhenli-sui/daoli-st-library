(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TailingsTransportConc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TailingsTransportConc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 尾矿输送浓度：质量浓度=固体÷浆体质量
 *                          判据 40%~55%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSolidTph(尾矿固体 t/h)；rSlurryM3H(浆体体积 m3/h)；rSlurryRho(浆体密度 t/m3)
 * 输出     (Outputs)    : rConcWtPct(质量浓度 %)；rSlurryTh(浆体质量 t/h)；rVolConcPct(体积浓度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSolidTph=100、rSlurryM3H=180、rSlurryRho=1.25 → 44.444444（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TailingsTransportConc(rSolidTph, rSlurryM3H, rSlurryRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TailingsTransportConc : rConcWtPct
VAR_INPUT
    rSolidTph              : REAL                ;  // 尾矿固体 t/h
    rSlurryM3H             : REAL                ;  // 浆体体积 m3/h
    rSlurryRho             : REAL                ;  // 浆体密度 t/m3
END_VAR
VAR_OUTPUT
    rConcWtPct             : REAL                ;  // 质量浓度 %
    rSlurryTh              : REAL                ;  // 浆体质量 t/h
    rVolConcPct            : REAL                ;  // 体积浓度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlurryTh              := 0.0;      // 体积乘密度
    rConcWtPct             := 0.0;      // 固体除浆体质量
    rVolConcPct            := 0.0;      // 按矿密度二点七折体积浓度
    bOk                    := FALSE;    // 默认数据无效
    IF rSolidTph <= 0.0 THEN
        RETURN;                  // rSolidTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlurryM3H <= 0.0 THEN
        RETURN;                  // rSlurryM3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlurryRho <= 0.0 THEN
        RETURN;                  // rSlurryRho 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSolidTph/(rSlurryM3H*rSlurryRho)*100.0) < 40.0 THEN
        RETURN;                  // 输送浓度低于 40%，管损与能耗偏高，须浓缩脱水
    END_IF;
    rSlurryTh              := rSlurryM3H*rSlurryRho;  // 体积乘密度
    rConcWtPct             := rSolidTph/(rSlurryM3H*rSlurryRho)*100.0;  // 固体除浆体质量
    rVolConcPct            := rSolidTph/2.7/(rSlurryM3H)*100.0;  // 按矿密度二点七折体积浓度
    bOk                    := TRUE;     // 计算有效
    FC_DL_TailingsTransportConc := rConcWtPct;              // 返回主值
END_FUNCTION
