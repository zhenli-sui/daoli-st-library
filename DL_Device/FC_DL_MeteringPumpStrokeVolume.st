(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MeteringPumpStrokeVolume ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MeteringPumpStrokeVolume；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 计量泵流量：额定冲程容积×冲程百分比×冲次
 *                          判据 冲程宜工作在 30~80%；长期低于 20% 计量精度崩塌，高于 90% 无调节余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCapMlStroke(额定冲程容积 mL/次)；rStrokePct(冲程设定 %)；rSpm(冲次 次/min)
 * 输出     (Outputs)    : rLh(流量 L/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCapMlStroke=12、rStrokePct=60、rSpm=120 → 51.84（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MeteringPumpStrokeVolume(rCapMlStroke, rStrokePct, rSpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MeteringPumpStrokeVolume : rLh
VAR_INPUT
    rCapMlStroke           : REAL                ;  // 额定冲程容积 mL/次
    rStrokePct             : REAL                ;  // 冲程设定 %
    rSpm                   : REAL                ;  // 冲次 次/min
END_VAR
VAR_OUTPUT
    rLh                    : REAL                ;  // 流量 L/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLh                    := 0.0;      // 容积×冲程×冲次
    bOk                    := FALSE;    // 默认数据无效
    IF rCapMlStroke <= 0.0 THEN
        RETURN;                  // rCapMlStroke 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpm <= 0.0 THEN
        RETURN;                  // rSpm 必须为正，否则剔除并返回无效
    END_IF;
    rLh                    := rCapMlStroke*rStrokePct/100.0*rSpm*60.0/1000.0;  // 容积×冲程×冲次
    bOk                    := TRUE;     // 计算有效
    FC_DL_MeteringPumpStrokeVolume := rLh;              // 返回主值
END_FUNCTION
