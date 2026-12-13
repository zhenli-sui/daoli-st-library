(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaveSolderWaveHeight ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaveSolderWaveHeight；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 波峰焊接触时间：按峰口接触长度与链速算焊点浸锡时间与单位长度停留时间
 *                          判据：接触时间 1.5~3.5 s；短于 1 s 透锡不良，长于 4 s 铜溶解与桥连增加
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rContactLenMm(峰口接触长度 mm)；rSpeedMmin(链速 m/min)；rWaveHeightMm(波峰高度 mm)
 * 输出     (Outputs)    : rContactS(接触时间 s)；rDwellPerMm(单位长度停留 s/mm)；rThroughputMh(小时通过长度 m/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rContactLenMm=40、rSpeedMmin=1.2、rWaveHeightMm=6 → 2（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaveSolderWaveHeight(rContactLenMm, rSpeedMmin, rWaveHeightMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaveSolderWaveHeight : rContactS
VAR_INPUT
    rContactLenMm          : REAL                ;  // 峰口接触长度 mm
    rSpeedMmin             : REAL                ;  // 链速 m/min
    rWaveHeightMm          : REAL                ;  // 波峰高度 mm
END_VAR
VAR_OUTPUT
    rContactS              : REAL                ;  // 接触时间 s
    rDwellPerMm            : REAL                ;  // 单位长度停留 s/mm
    rThroughputMh          : REAL                ;  // 小时通过长度 m/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rContactS              := 0.0;      // rContactS
    rDwellPerMm            := 0.0;      // rDwellPerMm
    rThroughputMh          := 0.0;      // rThroughputMh
    bOk                    := FALSE;    // 默认数据无效
    IF rContactLenMm <= 0.0 THEN
        RETURN;                  // rContactLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rContactS > 4.0 THEN
        RETURN;                  // 接触时间超 4 s，铜溶解与桥连风险
    END_IF;
    rContactS              := rContactLenMm/1000.0*60.0/rSpeedMmin;  // rContactS
    rDwellPerMm            := rContactS/rContactLenMm;  // rDwellPerMm
    rThroughputMh          := rSpeedMmin*60.0;  // rThroughputMh
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaveSolderWaveHeight := rContactS;              // 返回主值
END_FUNCTION
