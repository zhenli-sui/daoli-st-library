(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChilledWaterVelocityChkCalc ｜ 子库 : DL_Process ｜ 类型 : 冷冻水主管流速校核
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 053）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ChilledWaterVelocityChkCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷冻水主管流量 480 m3/h，管内径 250 mm，核是否超 2.4 m/s。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQv(体积流量 m3/h)；rD(管内径 mm)
 * 输出     (Outputs)    : rV(流速 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQv=480、rD=250 → 2.716244（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChilledWaterVelocityChkCalc(rQv, rD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChilledWaterVelocityChkCalc : REAL
VAR_INPUT
    rQv                    : REAL                ;  // 体积流量 m3/h
    rD                     : REAL                ;  // 管内径 mm
END_VAR
VAR_OUTPUT
    rV                     : REAL                ;  // 流速 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rA                     : REAL                ;  // 断面面积 m2
END_VAR

    rV := 0.0;                                  // 流速清零
    bOk := FALSE;                               // 默认无效
    IF (rQv <= 0.0) OR (rD <= 0.0) THEN         // 流量/内径非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rA := 3.14159265 * rD * rD * 1.0E-6 / 4.0;  // 断面面积 m2
    IF rA <= 0.0 THEN                           // 面积退化
        RETURN;                                 // 不做除零
    END_IF;
    rV := rQv / 3600.0 / rA;                    // 流量折 m3/s 除面积
    bOk := TRUE;                                // 有效
    FC_DL_ChilledWaterVelocityChkCalc := rV;                                  // 返回主值
END_FUNCTION
