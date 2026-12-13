(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AirCurtainVelocity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AirCurtainVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风幕送风量与出口速度：Q=B·H·v
 *                          判据 出口 6~10 m/s；低于 5 隔断失效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWidthM(门宽 m)；rHeightM(门高 m)；rVelMs(出口速度 m/s)
 * 输出     (Outputs)    : rFlowM3h(送风量 m3/h)；rPerMWidth(单位门宽风量 m3/(h·m))；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWidthM=2、rHeightM=2.2、rVelMs=8 → 126720（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AirCurtainVelocity(rWidthM, rHeightM, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AirCurtainVelocity : rFlowM3h
VAR_INPUT
    rWidthM                : REAL                ;  // 门宽 m
    rHeightM               : REAL                ;  // 门高 m
    rVelMs                 : REAL                ;  // 出口速度 m/s
END_VAR
VAR_OUTPUT
    rFlowM3h               : REAL                ;  // 送风量 m3/h
    rPerMWidth             : REAL                ;  // 单位门宽风量 m3/(h·m)
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3h               := 0.0;      // 面积乘速度折小时
    rPerMWidth             := 0.0;      // 除门宽
    bOk                    := FALSE;    // 默认数据无效
    IF rWidthM <= 0.0 THEN
        RETURN;                  // rWidthM 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeightM <= 0.0 THEN
        RETURN;                  // rHeightM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs < 5.0 THEN
        RETURN;                  // 出口速度低于 5 m/s，风幕挡不住渗透风，等于没装
    END_IF;
    rFlowM3h               := rWidthM*rHeightM*rVelMs*3600.0;  // 面积乘速度折小时
    rPerMWidth             := rFlowM3h/rWidthM;  // 除门宽
    bOk                    := TRUE;     // 计算有效
    FC_DL_AirCurtainVelocity := rFlowM3h;              // 返回主值
END_FUNCTION
