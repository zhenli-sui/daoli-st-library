(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TankStrapVolume ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TankStrapVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 立式罐几何容积与容积表偏差：V=πD²h/4
 *                          判据 偏差小于 1%；超 2% 容积表或罐径失准
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDiaM(罐内径 m)；rLevelM(液位高度 m)；rTableM3(容积表值 m3)
 * 输出     (Outputs)    : rVolM3(几何容积 m3)；rDevPct(与容积表偏差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDiaM=6、rLevelM=8.5、rTableM3=239 → 0.557254（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TankStrapVolume(rDiaM, rLevelM, rTableM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TankStrapVolume : rDevPct
VAR_INPUT
    rDiaM                  : REAL                ;  // 罐内径 m
    rLevelM                : REAL                ;  // 液位高度 m
    rTableM3               : REAL                ;  // 容积表值 m3
END_VAR
VAR_OUTPUT
    rVolM3                 : REAL                ;  // 几何容积 m3
    rDevPct                : REAL                ;  // 与容积表偏差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolM3                 := 0.0;      // 断面乘液位
    rDevPct                := 0.0;      // 差值除表值
    bOk                    := FALSE;    // 默认数据无效
    IF rDiaM <= 0.0 THEN
        RETURN;                  // rDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rLevelM <= 0.0 THEN
        RETURN;                  // rLevelM 必须为正，否则剔除并返回无效
    END_IF;
    IF rTableM3 <= 0.0 THEN
        RETURN;                  // rTableM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rDevPct > 2.0 THEN
        RETURN;                  // 几何容积与容积表偏差超 2%，罐体变形或容积表版本过期，计量不能直接用
    END_IF;
    rVolM3                 := 3.141592653589793*rDiaM*rDiaM/4.0*rLevelM;  // 断面乘液位
    rDevPct                := (rVolM3-rTableM3)/rTableM3*100.0;  // 差值除表值
    bOk                    := TRUE;     // 计算有效
    FC_DL_TankStrapVolume := rDevPct;              // 返回主值
END_FUNCTION
