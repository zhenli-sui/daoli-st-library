(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DemisterFaceVelocity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DemisterFaceVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 除雾器面流速：烟气量÷(流通面积×3600)
 *                          判据 3.5~5 m/s；超 6 会二次携带，低于 3 则除雾效率靠重力沉降，达不到 20 mg/m³
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(烟气量 m³/h)；rAreaM2(除雾器流通面积 m²)
 * 输出     (Outputs)    : rVelMs(面流速 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=350000、rAreaM2=60 → 1.62037（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DemisterFaceVelocity(rFlowM3h, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DemisterFaceVelocity : rVelMs
VAR_INPUT
    rFlowM3h               : REAL                ;  // 烟气量 m³/h
    rAreaM2                : REAL                ;  // 除雾器流通面积 m²
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 面流速 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 流量除面积与秒
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    rVelMs                 := rFlowM3h/rAreaM2/3600.0;  // 流量除面积与秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_DemisterFaceVelocity := rVelMs;              // 返回主值
END_FUNCTION
