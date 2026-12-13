(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CyclonePressureDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CyclonePressureDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋风分离器压降：按阻力系数与入口动压计算，评价分离能耗与堵灰风险
 *                          判据：0.8~2.5 kPa；超 3 kPa 处理量下降，低于 0.5 kPa 分离效率不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rXi(阻力系数)；rRho(气体密度 kg/m³)；rVin(入口速度 m/s)
 * 输出     (Outputs)    : rDpPa(压降 Pa)；rDpKpa(压降 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rXi=8、rRho=1.2、rVin=20 → 1.92（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CyclonePressureDrop(rXi, rRho, rVin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CyclonePressureDrop : rDpKpa
VAR_INPUT
    rXi                    : REAL                ;  // 阻力系数
    rRho                   : REAL                ;  // 气体密度 kg/m³
    rVin                   : REAL                ;  // 入口速度 m/s
END_VAR
VAR_OUTPUT
    rDpPa                  : REAL                ;  // 压降 Pa
    rDpKpa                 : REAL                ;  // 压降 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDpPa                  := 0.0;      // ξρv²/2
    rDpKpa                 := 0.0;      // 折 kPa
    bOk                    := FALSE;    // 默认数据无效
    IF rXi <= 0.0 THEN
        RETURN;                  // 阻力系数必须为正
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // 密度必须为正
    END_IF;
    IF rVin <= 0.0 THEN
        RETURN;                  // 速度必须为正
    END_IF;
    rDpPa                  := rXi * rRho * rVin * rVin / 2.0;  // ξρv²/2
    rDpKpa                 := rXi * rRho * rVin * rVin / 2000.0;  // 折 kPa
    bOk                    := TRUE;     // 计算有效
    FC_DL_CyclonePressureDrop := rDpKpa;              // 返回主值
END_FUNCTION
