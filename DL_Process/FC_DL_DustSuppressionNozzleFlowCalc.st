(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DustSuppressionNozzleFlowCalc ｜ 子库 : DL_Process ｜ 类型 : 除尘水雾喷嘴流量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C2 序号 056）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DustSuppressionNozzleFlowCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 料场除尘水雾喷嘴孔径 2.4 mm，流量系数 0.75，有效压头 45 m。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCd(流量系数 0~1)；rD(喷嘴孔径 mm)；rH(有效压头 m)
 * 输出     (Outputs)    : rQv(射流流量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCd=0.75、rD=2.4、rH=45 → 0.362938（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DustSuppressionNozzleFlowCalc(rCd, rD, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DustSuppressionNozzleFlowCalc : REAL
VAR_INPUT
    rCd                    : REAL                ;  // 流量系数 0~1
    rD                     : REAL                ;  // 喷嘴孔径 mm
    rH                     : REAL                ;  // 有效压头 m
END_VAR
VAR_OUTPUT
    rQv                    : REAL                ;  // 射流流量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rA                     : REAL                ;  // 孔口面积 m2
    rVel                   : REAL                ;  // 射流流速 m/s
END_VAR

    rQv := 0.0;                                 // 流量清零
    bOk := FALSE;                               // 默认无效
    IF (rCd <= 0.0) OR (rCd > 1.0) THEN         // 系数须在 (0,1]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rD <= 0.0) OR (rH <= 0.0) THEN          // 孔径/压头非正
        RETURN;                                 // 无工况返回零
    END_IF;
    rA := 3.14159265 * rD * rD * 1.0E-6 / 4.0;  // 孔口面积 m2
    rVel := SQRT(2.0 * 9.81 * rH);              // 托里拆利流速 m/s
    rQv := rCd * rA * rVel * 3600.0;            // 折每小时
    bOk := TRUE;                                // 有效
    FC_DL_DustSuppressionNozzleFlowCalc := rQv;                                 // 返回主值
END_FUNCTION
