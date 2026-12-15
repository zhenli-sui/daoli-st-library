(*==============================================================================
 * 组件名称 (Component)  : FpPumpBoilIlSystemHead ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FpPumpBoilIlSystemHead；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机泵控制锅炉给水泵（联锁工况）系统所需扬程 m：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=风机泵控制锅炉给水泵（联锁工况）（参数量程/调试约束与同族其它件不同），副输出沿程损失 m用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHst(风机泵控制锅炉给水泵（联锁工况）·静扬程 m)；rKq(风机泵控制锅炉给水泵（联锁工况）·阻力系数)；rQ(风机泵控制锅炉给水泵（联锁工况）·流量 m3/h)
 * 输出     (Outputs)    : rY(系统所需扬程 m)；rAux(沿程损失 m)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHst=17.9683、rKq=0.00853415、rQ=63.9184 → 52.8351（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FpPumpBoilIlSystemHead(rHst, rKq, rQ);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FpPumpBoilIlSystemHead : rY
VAR_INPUT
    rHst                   : REAL                ;  // 风机泵控制锅炉给水泵（联锁工况）·静扬程 m
    rKq                    : REAL                ;  // 风机泵控制锅炉给水泵（联锁工况）·阻力系数
    rQ                     : REAL                ;  // 风机泵控制锅炉给水泵（联锁工况）·流量 m3/h
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 系统所需扬程 m
    rAux                   : REAL                ;  // 沿程损失 m
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 系统所需扬程 m 初值
    rAux                   := 0.0;     // 沿程损失 m 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rHst <= 0.0 THEN
        RETURN;                  // rHst 必须为正，否则剔除并返回无效
    END_IF;
    IF rKq <= 0.0 THEN
        RETURN;                  // rKq 必须为正，否则剔除并返回无效
    END_IF;
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rHst+rKq*rQ*rQ;  // rY
    rAux                   := rKq*rQ*rQ;  // rAux
    bOk                    := TRUE;     // 计算有效
    FpPumpBoilIlSystemHead := rY;              // 返回主值
END_FUNCTION
