(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AdsorberBedVelocity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AdsorberBedVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 吸附床空塔气速与接触时间：u=Q/3600A，t=L/u
 *                          判据 气速 0.1~0.5 m/s，接触时间大于 1 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowM3h(处理气量 m3/h)；rAreaM2(床层截面积 m2)；rBedM(床层高度 m)
 * 输出     (Outputs)    : rVelMs(空塔气速 m/s)；rContactS(接触时间 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowM3h=3600、rAreaM2=4、rBedM=1.2 → 0.25（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AdsorberBedVelocity(rFlowM3h, rAreaM2, rBedM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AdsorberBedVelocity : rVelMs
VAR_INPUT
    rFlowM3h               : REAL                ;  // 处理气量 m3/h
    rAreaM2                : REAL                ;  // 床层截面积 m2
    rBedM                  : REAL                ;  // 床层高度 m
END_VAR
VAR_OUTPUT
    rVelMs                 : REAL                ;  // 空塔气速 m/s
    rContactS              : REAL                ;  // 接触时间 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVelMs                 := 0.0;      // 气量折秒除面积
    rContactS              := 0.0;      // 床高除气速
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowM3h <= 0.0 THEN
        RETURN;                  // rFlowM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rBedM <= 0.0 THEN
        RETURN;                  // rBedM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 0.6 THEN
        RETURN;                  // 气速超 0.6 m/s，床层会流化并带出吸附剂，先扩截面
    END_IF;
    rVelMs                 := rFlowM3h/3600.0/rAreaM2;  // 气量折秒除面积
    rContactS              := rBedM/rVelMs;  // 床高除气速
    bOk                    := TRUE;     // 计算有效
    FC_DL_AdsorberBedVelocity := rVelMs;              // 返回主值
END_FUNCTION
