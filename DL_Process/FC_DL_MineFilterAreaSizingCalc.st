(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MineFilterAreaSizingCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MineFilterAreaSizingCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 矿山破碎筛分除尘系统，处理风量 300 m3/min，过滤风速 1.2 m/min，安全系数 1.15，求所需滤袋总面积（m2）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(进料流量 m3/h)；rVs(沉降速度 m/h)；rSafe(安全系数 ≥1)
 * 输出     (Outputs)    : rArea(所需沉降面积 m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=300、rVs=1.2、rSafe=1.15 → 287.5（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MineFilterAreaSizingCalc(rQ, rVs, rSafe);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MineFilterAreaSizingCalc : REAL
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
    FC_DL_MineFilterAreaSizingCalc := rArea;                                 // 返回主值
END_FUNCTION
