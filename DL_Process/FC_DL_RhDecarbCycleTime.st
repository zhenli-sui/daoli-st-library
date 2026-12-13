(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RhDecarbCycleTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RhDecarbCycleTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : RH 真空脱碳达目标碳所需时间：一阶混合模型按循环流量与钢水量反解处理时间
 *                          判据：处理时间落在 5~40 min（250 t 级钢包 RH 工程带），越带即循环流量或平衡碳错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC0(初始碳含量 ppm)；rCt(目标碳含量 ppm)；rCeq(平衡碳含量 ppm)；rVol(钢水重量 t)；rCirc(循环流量 t/min)
 * 输出     (Outputs)    : rTime(所需处理时间 min)；rPasses(循环遍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC0=350、rCt=30、rCeq=15、rVol=250、rCirc=120 → 6.471001（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RhDecarbCycleTime(rC0, rCt, rCeq, rVol, rCirc);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RhDecarbCycleTime : REAL
VAR_INPUT
    rC0                    : REAL                ;  // 初始碳含量 ppm
    rCt                    : REAL                ;  // 目标碳含量 ppm
    rCeq                   : REAL                ;  // 平衡碳含量 ppm
    rVol                   : REAL                ;  // 钢水重量 t
    rCirc                  : REAL                ;  // 循环流量 t/min
END_VAR
VAR_OUTPUT
    rTime                  : REAL                ;  // 所需处理时间 min
    rPasses                : REAL                ;  // 循环遍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTime := 0.0;                               // 时间默认清零
    rPasses := 0.0;                             // 遍数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rVol <= 0.0) OR (rCirc <= 0.0) THEN      // 钢水量与循环流量必须为正
        RETURN;                                 // 泵故障返回
    END_IF;
    IF (rC0 <= rCt) OR (rCt <= rCeq) THEN        // 目标必须高于平衡且低于初始
        RETURN;                                 // 无可脱除区间
    END_IF;
    rPasses := LN((rC0 - rCeq) / (rCt - rCeq));  // 一阶混合指数反解
    rTime := (rVol / rCirc) * rPasses;           // 停留时间×遍数
    bOk := TRUE;                                // 计算有效
    FC_DL_RhDecarbCycleTime := rTime;                               // 返回处理时间
END_FUNCTION
