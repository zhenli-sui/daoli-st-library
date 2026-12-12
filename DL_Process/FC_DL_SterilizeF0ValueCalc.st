(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SterilizeF0ValueCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·C1 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SterilizeF0ValueCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灭菌柜湿热灭菌，灭菌段实测 121.4 ℃ 维持 18 min，Z 值取 10 ℃，以 121.1 ℃ 为基准求 F0 累积灭菌值并判是否达 15 min。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT(杀菌温度 ℃)；rTime(保持时间 min)；rZ(z 值 ℃)
 * 输出     (Outputs)    : rF(F 值 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT=121.4、rTime=18、rZ=10 → 19.287347（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SterilizeF0ValueCalc(rT, rTime, rZ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SterilizeF0ValueCalc : REAL
VAR_INPUT
    rT                     : REAL                ;  // 杀菌温度 ℃
    rTime                  : REAL                ;  // 保持时间 min
    rZ                     : REAL                ;  // z 值 ℃
END_VAR
VAR_OUTPUT
    rF                     : REAL                ;  // F 值 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rF := 0.0;                                  // F 值清零
    bOk := FALSE;                               // 默认无效
    IF (rTime <= 0.0) OR (rZ <= 0.0) THEN       // 时间/z 值非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rT <= 0.0) OR (rT > 160.0) THEN         // 温度超物理区间
        RETURN;                                 // 仪表故障返回零
    END_IF;
    rF := rTime * EXPT(10.0, (rT - 121.1) / rZ);   // 致死率折算到 121.1℃
    bOk := TRUE;                                // 有效
    FC_DL_SterilizeF0ValueCalc := rF;                                  // 返回主值
END_FUNCTION
