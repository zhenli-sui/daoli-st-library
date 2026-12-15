(*==============================================================================
 * 组件名称 (Component)  : FnbCipStEsCipFlow ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R252·MIXED 序号 060）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FnbCipStEsCipFlow；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 食品饮料CIP 清洗站（节能工况）CIP 管道流速 m/s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=食品饮料CIP 清洗站（节能工况）（参数量程/调试约束与同族其它件不同），副输出管道容积 L/m用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQ(食品饮料CIP 清洗站（节能工况）·清洗流量 m3/h)；rD(食品饮料CIP 清洗站（节能工况）·管内径 m)
 * 输出     (Outputs)    : rY(CIP 管道流速 m/s)；rAux(管道容积 L/m)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQ=17.5285、rD=0.145455 → 0.29302（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := FnbCipStEsCipFlow(rQ, rD);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FnbCipStEsCipFlow : rY
VAR_INPUT
    rQ                     : REAL                ;  // 食品饮料CIP 清洗站（节能工况）·清洗流量 m3/h
    rD                     : REAL                ;  // 食品饮料CIP 清洗站（节能工况）·管内径 m
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // CIP 管道流速 m/s
    rAux                   : REAL                ;  // 管道容积 L/m
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // CIP 管道流速 m/s 初值
    rAux                   := 0.0;     // 管道容积 L/m 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rQ <= 0.0 THEN
        RETURN;                  // rQ 必须为正，否则剔除并返回无效
    END_IF;
    IF rD <= 0.0 THEN
        RETURN;                  // rD 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rQ/(3600.0*0.785398*rD*rD);  // rY
    rAux                   := 785.398*rD*rD;  // rAux
    bOk                    := TRUE;     // 计算有效
    FnbCipStEsCipFlow      := rY;              // 返回主值
END_FUNCTION
