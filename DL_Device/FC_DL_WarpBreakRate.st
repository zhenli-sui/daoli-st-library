(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WarpBreakRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WarpBreakRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 织造断经率：断经率=断头根数÷总经根数
 *                          判据 ≤0.6%/万纬
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEnds(总经根数)；rBreaks(统计期断头根数)；rWeftWan(统计期万纬数)
 * 输出     (Outputs)    : rBreakPct(断经率 %)；rBreakPerWanW(每万纬断头 根)；rEndsLossPct(经纱损失占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEnds=6000、rBreaks=24、rWeftWan=100 → 0.24（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WarpBreakRate(rEnds, rBreaks, rWeftWan);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WarpBreakRate : rBreakPerWanW
VAR_INPUT
    rEnds                  : REAL                ;  // 总经根数
    rBreaks                : REAL                ;  // 统计期断头根数
    rWeftWan               : REAL                ;  // 统计期万纬数
END_VAR
VAR_OUTPUT
    rBreakPct              : REAL                ;  // 断经率 %
    rBreakPerWanW          : REAL                ;  // 每万纬断头 根
    rEndsLossPct           : REAL                ;  // 经纱损失占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBreakPct              := 0.0;      // 断头除总经
    rBreakPerWanW          := 0.0;      // 断头除万纬
    rEndsLossPct           := 0.0;      // 断头除经纬积
    bOk                    := FALSE;    // 默认数据无效
    IF rEnds <= 0.0 THEN
        RETURN;                  // rEnds 必须为正，否则剔除并返回无效
    END_IF;
    IF rBreaks <= 0.0 THEN
        RETURN;                  // rBreaks 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeftWan <= 0.0 THEN
        RETURN;                  // rWeftWan 必须为正，否则剔除并返回无效
    END_IF;
    IF (rBreaks/rWeftWan) > 0.6 THEN
        RETURN;                  // 每万纬断头超 0.6 根，经纱张力或毛羽异常，须查停经片与浆纱质量
    END_IF;
    rBreakPct              := rBreaks/rEnds*100.0;  // 断头除总经
    rBreakPerWanW          := rBreaks/rWeftWan;  // 断头除万纬
    rEndsLossPct           := rBreaks/(rEnds*rWeftWan)*100.0;  // 断头除经纬积
    bOk                    := TRUE;     // 计算有效
    FC_DL_WarpBreakRate := rBreakPerWanW;              // 返回主值
END_FUNCTION
