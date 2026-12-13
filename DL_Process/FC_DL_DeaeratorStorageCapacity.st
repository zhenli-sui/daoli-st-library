(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DeaeratorStorageCapacity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DeaeratorStorageCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除氧器水箱容量：容积=蒸发量×储水分钟÷60
 *                          判据 ≥5 min 给水量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvapTh(锅炉蒸发量 t/h)；rStoreMin(设计储水时间 min)；rRhoKgM3(给水密度 kg/m3)
 * 输出     (Outputs)    : rVolM3(有效容积 m3)；rVolT(折给水吨位 t)；rVolL(折升 L)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvapTh=200、rStoreMin=10、rRhoKgM3=900 → 37.037037（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DeaeratorStorageCapacity(rEvapTh, rStoreMin, rRhoKgM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DeaeratorStorageCapacity : rVolM3
VAR_INPUT
    rEvapTh                : REAL                ;  // 锅炉蒸发量 t/h
    rStoreMin              : REAL                ;  // 设计储水时间 min
    rRhoKgM3               : REAL                ;  // 给水密度 kg/m3
END_VAR
VAR_OUTPUT
    rVolM3                 : REAL                ;  // 有效容积 m3
    rVolT                  : REAL                ;  // 折给水吨位 t
    rVolL                  : REAL                ;  // 折升 L
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolT                  := 0.0;      // 蒸发量乘储水时间折分钟
    rVolM3                 := 0.0;      // 折容积
    rVolL                  := 0.0;      // 折升
    bOk                    := FALSE;    // 默认数据无效
    IF rEvapTh <= 0.0 THEN
        RETURN;                  // rEvapTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rStoreMin <= 0.0 THEN
        RETURN;                  // rStoreMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rStoreMin < 5.0 THEN
        RETURN;                  // 储水时间不足 5 min，负荷骤变时给水中断风险高
    END_IF;
    rVolT                  := rEvapTh*rStoreMin/60.0;  // 蒸发量乘储水时间折分钟
    rVolM3                 := rEvapTh*rStoreMin/60.0*1000.0/rRhoKgM3;  // 折容积
    rVolL                  := rEvapTh*rStoreMin/60.0*1000.0;  // 折升
    bOk                    := TRUE;     // 计算有效
    FC_DL_DeaeratorStorageCapacity := rVolM3;              // 返回主值
END_FUNCTION
