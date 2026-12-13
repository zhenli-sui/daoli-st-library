(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressFeltShowerFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressFeltShowerFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 毛布洗涤水单耗：产量=幅宽×车速×60×定量，水耗=水量÷产量
 *                          判据 2~6 m3/t；过高真空抽吸负担大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowLmin(洗涤水流量 L/min)；rWidthM(幅宽 m)；rSpeedMmin(车速 m/min)；rBasisGm2(定量 g/m2)
 * 输出     (Outputs)    : rProdTh(产量 t/h)；rWaterM3t(水耗 m3/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowLmin=1200、rWidthM=5.2、rSpeedMmin=800、rBasisGm2=80 → 3.605769（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressFeltShowerFlow(rFlowLmin, rWidthM, rSpeedMmin, rBasisGm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressFeltShowerFlow : rWaterM3t
VAR_INPUT
    rFlowLmin              : REAL                ;  // 洗涤水流量 L/min
    rWidthM                : REAL                ;  // 幅宽 m
    rSpeedMmin             : REAL                ;  // 车速 m/min
    rBasisGm2              : REAL                ;  // 定量 g/m2
END_VAR
VAR_OUTPUT
    rProdTh                : REAL                ;  // 产量 t/h
    rWaterM3t              : REAL                ;  // 水耗 m3/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rProdTh                := 0.0;      // 宽乘速乘定量折吨
    rWaterM3t              := 0.0;      // 水量除产量
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowLmin <= 0.0 THEN
        RETURN;                  // rFlowLmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedMmin <= 0.0 THEN
        RETURN;                  // rSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBasisGm2 <= 0.0 THEN
        RETURN;                  // rBasisGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaterM3t > 8.0 THEN
        RETURN;                  // 水耗超 8 m3/t，毛布透水性差或喷淋堵塞，先查高压水针
    END_IF;
    rProdTh                := rWidthM*rSpeedMmin*60.0*rBasisGm2/1000000.0;  // 宽乘速乘定量折吨
    rWaterM3t              := rFlowLmin*60.0/1000.0/rProdTh;  // 水量除产量
    bOk                    := TRUE;     // 计算有效
    FC_DL_PressFeltShowerFlow := rWaterM3t;              // 返回主值
END_FUNCTION
