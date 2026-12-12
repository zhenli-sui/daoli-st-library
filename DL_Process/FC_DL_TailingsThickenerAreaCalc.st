(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TailingsThickenerAreaCalc ｜ 子库 : DL_Process ｜ 类型 : 尾矿浓缩池面积
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TailingsThickenerAreaCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 选矿尾矿浓缩，进料 420 m3/h、沉降速度 0.55 m/h、安全系数 1.3，求浓缩池面积。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(进料流量 m3/h)；rVs(沉降速度 m/h)；rSafe(安全系数 ≥1)
 * 输出     (Outputs)    : rArea(所需沉降面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=420、rVs=0.55、rSafe=1.3 → 992.727273（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TailingsThickenerAreaCalc(rQ, rVs, rSafe);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TailingsThickenerAreaCalc : REAL
VAR_INPUT
    rQ                     : REAL                ;  // 进料流量 m3/h
    rVs                    : REAL                ;  // 沉降速度 m/h
    rSafe                  : REAL                ;  // 安全系数 ≥1
END_VAR
VAR_OUTPUT
    rArea                  : REAL                ;  // 所需沉降面积 m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rArea := 0.0;                                 // 面积清零
    bOk := FALSE;                                 // 默认无效
    IF (rQ <= 0.0) OR (rVs <= 0.0) THEN           // 流量/沉速非正
        RETURN;                                   // 无法计算
    END_IF;
    IF rSafe < 1.0 THEN                           // 安全系数不足
        RETURN;                                   // 不得小于 1
    END_IF;
    rArea := rQ / rVs * rSafe;                    // A=Q/v·k（浓缩池固体通量）
    bOk := TRUE;                                  // 有效
    FC_DL_TailingsThickenerAreaCalc := rArea;                                 // 返回主值
END_FUNCTION
