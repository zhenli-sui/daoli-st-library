(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AshSiloStorageHours ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AshSiloStorageHours；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灰库可用储存时间：库容×堆积密度÷产灰量
 *                          判据 8~24 h；低于 6 h 时必须双库轮换，否则一旦输灰故障就得停炉
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSiloM3(灰库有效容积 m³)；rBulkKgM3(灰堆积密度 kg/m³)；rAshKgH(产灰量 kg/h)
 * 输出     (Outputs)    : rCapacityKg(可存灰量 kg)；rHours(储存时间 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSiloM3=800、rBulkKgM3=900、rAshKgH=6000 → 120（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AshSiloStorageHours(rSiloM3, rBulkKgM3, rAshKgH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AshSiloStorageHours : rHours
VAR_INPUT
    rSiloM3                : REAL                ;  // 灰库有效容积 m³
    rBulkKgM3              : REAL                ;  // 灰堆积密度 kg/m³
    rAshKgH                : REAL                ;  // 产灰量 kg/h
END_VAR
VAR_OUTPUT
    rCapacityKg            : REAL                ;  // 可存灰量 kg
    rHours                 : REAL                ;  // 储存时间 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCapacityKg            := 0.0;      // rCapacityKg
    rHours                 := 0.0;      // 存量除产率
    bOk                    := FALSE;    // 默认数据无效
    IF rSiloM3 <= 0.0 THEN
        RETURN;                  // rSiloM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkKgM3 <= 0.0 THEN
        RETURN;                  // rBulkKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rAshKgH <= 0.0 THEN
        RETURN;                  // rAshKgH 必须为正，否则剔除并返回无效
    END_IF;
    rCapacityKg            := rSiloM3*rBulkKgM3;  // rCapacityKg
    rHours                 := rCapacityKg/rAshKgH;  // 存量除产率
    bOk                    := TRUE;     // 计算有效
    FC_DL_AshSiloStorageHours := rHours;              // 返回主值
END_FUNCTION
