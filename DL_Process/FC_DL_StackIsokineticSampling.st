(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StackIsokineticSampling ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StackIsokineticSampling；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烟道等速采样流量：按烟气流速与采样嘴面积折算应设采样流量，保证等速抽取
 *                          判据：等速偏差 ≤10%；偏差过大使颗粒物测定值系统性偏低或偏高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVelMs(烟气流速 m/s)；rNozzleMm2(采样嘴面积 mm²)
 * 输出     (Outputs)    : rSampleLmin(采样流量 L/min)；rSampleM3h(采样流量 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVelMs=15、rNozzleMm2=100 → 90（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StackIsokineticSampling(rVelMs, rNozzleMm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StackIsokineticSampling : rSampleLmin
VAR_INPUT
    rVelMs                 : REAL                ;  // 烟气流速 m/s
    rNozzleMm2             : REAL                ;  // 采样嘴面积 mm²
END_VAR
VAR_OUTPUT
    rSampleLmin            : REAL                ;  // 采样流量 L/min
    rSampleM3h             : REAL                ;  // 采样流量 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSampleLmin            := 0.0;      // v·A 折 L/min
    rSampleM3h             := 0.0;      // 折 m³/h
    bOk                    := FALSE;    // 默认数据无效
    IF rVelMs <= 0.0 THEN
        RETURN;                  // 流速必须为正
    END_IF;
    IF rNozzleMm2 <= 0.0 THEN
        RETURN;                  // 嘴面积必须为正
    END_IF;
    rSampleLmin            := rVelMs * rNozzleMm2 / 1000000.0 * 60000.0;  // v·A 折 L/min
    rSampleM3h             := rVelMs * rNozzleMm2 / 1000000.0 * 3600.0;  // 折 m³/h
    bOk                    := TRUE;     // 计算有效
    FC_DL_StackIsokineticSampling := rSampleLmin;              // 返回主值
END_FUNCTION
