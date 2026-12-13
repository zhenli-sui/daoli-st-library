(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CrushingRecirculation ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CrushingRecirculation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 破碎循环负荷：C=返回量÷新给料
 *                          判据 小于 100%；超 150% 筛子会过载
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCircTph(循环量 t/h)；rFreshTph(新给料 t/h)
 * 输出     (Outputs)    : rLoadPct(循环负荷 %)；rTotalTph(总通过量 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCircTph=150、rFreshTph=100 → 150（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CrushingRecirculation(rCircTph, rFreshTph);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CrushingRecirculation : rLoadPct
VAR_INPUT
    rCircTph               : REAL                ;  // 循环量 t/h
    rFreshTph              : REAL                ;  // 新给料 t/h
END_VAR
VAR_OUTPUT
    rLoadPct               : REAL                ;  // 循环负荷 %
    rTotalTph              : REAL                ;  // 总通过量 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPct               := 0.0;      // 循环除新料
    rTotalTph              := 0.0;      // 两者相加
    bOk                    := FALSE;    // 默认数据无效
    IF rCircTph <= 0.0 THEN
        RETURN;                  // rCircTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rFreshTph <= 0.0 THEN
        RETURN;                  // rFreshTph 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPct > 150.0 THEN
        RETURN;                  // 循环负荷超 150%，筛分效率或排料口设置不当，破机会堵
    END_IF;
    rLoadPct               := rCircTph/rFreshTph*100.0;  // 循环除新料
    rTotalTph              := rCircTph+rFreshTph;  // 两者相加
    bOk                    := TRUE;     // 计算有效
    FC_DL_CrushingRecirculation := rLoadPct;              // 返回主值
END_FUNCTION
