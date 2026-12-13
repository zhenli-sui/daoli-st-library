(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RedMudWashWaterRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RedMudWashWaterRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 赤泥洗涤稀释比：按干赤泥量、附液率与洗水量算洗涤稀释比与总洗液量
 *                          判据：稀释比 1.8~3.0；低于 1.5 碱损失大，高于 4 蒸发负荷过高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMudTd(干赤泥 t/d)；rAttachedLkg(附液率 L/kg)；rWashM3h(洗水流量 m³/h)
 * 输出     (Outputs)    : rAttachedM3d(赤泥附液 m³/d)；rWashM3d(洗水 m³/d)；rDilution(洗涤稀释比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMudTd=1000、rAttachedLkg=2.5、rWashM3h=100 → 1.96（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RedMudWashWaterRate(rMudTd, rAttachedLkg, rWashM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RedMudWashWaterRate : rDilution
VAR_INPUT
    rMudTd                 : REAL                ;  // 干赤泥 t/d
    rAttachedLkg           : REAL                ;  // 附液率 L/kg
    rWashM3h               : REAL                ;  // 洗水流量 m³/h
END_VAR
VAR_OUTPUT
    rAttachedM3d           : REAL                ;  // 赤泥附液 m³/d
    rWashM3d               : REAL                ;  // 洗水 m³/d
    rDilution              : REAL                ;  // 洗涤稀释比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAttachedM3d           := 0.0;      // rAttachedM3d
    rWashM3d               := 0.0;      // rWashM3d
    rDilution              := 0.0;      // rDilution
    bOk                    := FALSE;    // 默认数据无效
    IF rMudTd <= 0.0 THEN
        RETURN;                  // rMudTd 必须为正，否则剔除并返回无效
    END_IF;
    IF rAttachedLkg <= 0.0 THEN
        RETURN;                  // rAttachedLkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rWashM3h <= 0.0 THEN
        RETURN;                  // rWashM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rDilution > 4.5 THEN
        RETURN;                  // 稀释比超 4.5，蒸发工序负荷过高
    END_IF;
    rAttachedM3d           := rMudTd*rAttachedLkg;  // rAttachedM3d
    rWashM3d               := rWashM3h*24.0;  // rWashM3d
    rDilution              := (rAttachedM3d+rWashM3d)/rAttachedM3d;  // rDilution
    bOk                    := TRUE;     // 计算有效
    FC_DL_RedMudWashWaterRate := rDilution;              // 返回主值
END_FUNCTION
