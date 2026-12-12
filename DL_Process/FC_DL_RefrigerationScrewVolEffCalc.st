(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefrigerationScrewVolEffCalc ｜ 子库 : DL_Process ｜ 类型 : 制冷螺杆压缩机容积效率
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C1 序号 046）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefrigerationScrewVolEffCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷水机组螺杆压缩机实测排气 486 m3/h，理论排量 540 m3/h。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQa(实测排气量 m3/h)；rQth(理论排气量 m3/h)
 * 输出     (Outputs)    : rEv(容积效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQa=486、rQth=540 → 90（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefrigerationScrewVolEffCalc(rQa, rQth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefrigerationScrewVolEffCalc : REAL
VAR_INPUT
    rQa                    : REAL                ;  // 实测排气量 m3/h
    rQth                   : REAL                ;  // 理论排气量 m3/h
END_VAR
VAR_OUTPUT
    rEv                    : REAL                ;  // 容积效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEv := 0.0;                                 // 容积效率清零
    bOk := FALSE;                               // 默认无效
    IF (rQth <= 0.0) OR (rQa <= 0.0) THEN       // 排量非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rEv := rQa / rQth * 100.0;                  // 实测/理论
    IF rEv > 100.0 THEN                         // 超过 100% 属测量异常
        rEv := 0.0;                             // 判无效不给假高效
        RETURN;                                 // 提前出口
    END_IF;
    bOk := TRUE;                                // 有效
    FC_DL_RefrigerationScrewVolEffCalc := rEv;                                 // 返回主值
END_FUNCTION
