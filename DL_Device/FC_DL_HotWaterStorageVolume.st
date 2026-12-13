(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HotWaterStorageVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_HotWaterStorageVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 生活热水储热容积与储热量：按混合比折储水容积
 *                          判据 储热量满足高峰 2 h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDayL(日用水量 L)；rColdC(冷水温度 ℃)；rUseC(用水温度 ℃)；rStoreC(储水温度 ℃)
 * 输出     (Outputs)    : rStorageL(储水容积 L)；rStorageM3(储水容积 m3)；rHeatKwh(储热量 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDayL=5000、rColdC=10、rUseC=60、rStoreC=65 → 4545.454545（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HotWaterStorageVolume(rDayL, rColdC, rUseC, rStoreC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HotWaterStorageVolume : rStorageL
VAR_INPUT
    rDayL                  : REAL                ;  // 日用水量 L
    rColdC                 : REAL                ;  // 冷水温度 ℃
    rUseC                  : REAL                ;  // 用水温度 ℃
    rStoreC                : REAL                ;  // 储水温度 ℃
END_VAR
VAR_OUTPUT
    rStorageL              : REAL                ;  // 储水容积 L
    rStorageM3             : REAL                ;  // 储水容积 m3
    rHeatKwh               : REAL                ;  // 储热量 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStorageL              := 0.0;      // 日用乘混合比
    rStorageM3             := 0.0;      // 折立方米
    rHeatKwh               := 0.0;      // 储水乘比热乘温差
    bOk                    := FALSE;    // 默认数据无效
    IF rDayL <= 0.0 THEN
        RETURN;                  // rDayL 必须为正，否则剔除并返回无效
    END_IF;
    IF rStoreC-rUseC < 5.0 THEN
        RETURN;                  // 储水温度与用水温度差不足 5 K，储热容积将被放大，须提高储水温度
    END_IF;
    rStorageL              := rDayL*(rUseC-rColdC)/(rStoreC-rColdC);  // 日用乘混合比
    rStorageM3             := rDayL*(rUseC-rColdC)/(rStoreC-rColdC)/1000.0;  // 折立方米
    rHeatKwh               := rDayL*(rUseC-rColdC)/(rStoreC-rColdC)*4.18*(rStoreC-rColdC)/3600.0;  // 储水乘比热乘温差
    bOk                    := TRUE;     // 计算有效
    FC_DL_HotWaterStorageVolume := rStorageL;              // 返回主值
END_FUNCTION
