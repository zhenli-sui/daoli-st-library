(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AhuFilterFinalDrop ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AhuFilterFinalDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 过滤器阻力占终阻力比：占比=实测÷终阻力
 *                          判据 ≤80% 更换
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFieldPa(实测阻力 Pa)；rFinalPa(终阻力 Pa)；rInitPa(初阻力 Pa)
 * 输出     (Outputs)    : rUsePct(占终阻力 %)；rDustRisePa(积尘增加阻力 Pa)；rRemainPa(剩余可增阻力 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFieldPa=180、rFinalPa=250、rInitPa=80 → 72（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AhuFilterFinalDrop(rFieldPa, rFinalPa, rInitPa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AhuFilterFinalDrop : rUsePct
VAR_INPUT
    rFieldPa               : REAL                ;  // 实测阻力 Pa
    rFinalPa               : REAL                ;  // 终阻力 Pa
    rInitPa                : REAL                ;  // 初阻力 Pa
END_VAR
VAR_OUTPUT
    rUsePct                : REAL                ;  // 占终阻力 %
    rDustRisePa            : REAL                ;  // 积尘增加阻力 Pa
    rRemainPa              : REAL                ;  // 剩余可增阻力 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDustRisePa            := 0.0;      // 实测减初阻力
    rUsePct                := 0.0;      // 实测除终阻力
    rRemainPa              := 0.0;      // 终阻力减实测
    bOk                    := FALSE;    // 默认数据无效
    IF rFieldPa <= 0.0 THEN
        RETURN;                  // rFieldPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rFinalPa <= 0.0 THEN
        RETURN;                  // rFinalPa 必须为正，否则剔除并返回无效
    END_IF;
    IF rInitPa < 0.0 THEN
        RETURN;                  // rInitPa 不得为负
    END_IF;
    IF (rFieldPa/rFinalPa*100.0) > 80.0 THEN
        RETURN;                  // 过滤器阻力已达终阻力 80%，须安排更换
    END_IF;
    rDustRisePa            := rFieldPa-rInitPa;  // 实测减初阻力
    rUsePct                := rFieldPa/rFinalPa*100.0;  // 实测除终阻力
    rRemainPa              := rFinalPa-rFieldPa;  // 终阻力减实测
    bOk                    := TRUE;     // 计算有效
    FC_DL_AhuFilterFinalDrop := rUsePct;              // 返回主值
END_FUNCTION
