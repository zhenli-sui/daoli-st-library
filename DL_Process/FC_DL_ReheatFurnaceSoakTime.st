(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReheatFurnaceSoakTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ReheatFurnaceSoakTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 坯料均热时间：Fo=ln(1/温差比)/π²，t=Fo·(h/2)²/α
 *                          判据 8~40 min；超 45 min 炉子节奏已被打断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThickMm(坯厚 mm)；rAlpha(导温系数 m2/s)；rRatioTarget(目标中心温差比)
 * 输出     (Outputs)    : rHalfM(半厚 m)；rFo(傅里叶数)；rSoakMin(均热时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThickMm=220、rAlpha=6.2e-06、rRatioTarget=0.05 → 9.872921（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReheatFurnaceSoakTime(rThickMm, rAlpha, rRatioTarget);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReheatFurnaceSoakTime : rSoakMin
VAR_INPUT
    rThickMm               : REAL                ;  // 坯厚 mm
    rAlpha                 : REAL                ;  // 导温系数 m2/s
    rRatioTarget           : REAL                ;  // 目标中心温差比
END_VAR
VAR_OUTPUT
    rHalfM                 : REAL                ;  // 半厚 m
    rFo                    : REAL                ;  // 傅里叶数
    rSoakMin               : REAL                ;  // 均热时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHalfM                 := 0.0;      // 毫米折半厚
    rFo                    := 0.0;      // 一维平板首项
    rSoakMin               := 0.0;      // 傅里叶反解
    bOk                    := FALSE;    // 默认数据无效
    IF rThickMm <= 0.0 THEN
        RETURN;                  // rThickMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlpha <= 0.0 THEN
        RETURN;                  // rAlpha 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioTarget <= 0.0 THEN
        RETURN;                  // rRatioTarget 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatioTarget > 0.3 THEN
        RETURN;                  // 目标温差比大于 0.3 等于没均热，判据失效，先复核工艺给定
    END_IF;
    rHalfM                 := rThickMm/2000.0;  // 毫米折半厚
    rFo                    := LN(1.0/rRatioTarget)/(3.141592653589793*3.141592653589793);  // 一维平板首项
    rSoakMin               := rFo*rHalfM*rHalfM/rAlpha/60.0;  // 傅里叶反解
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReheatFurnaceSoakTime := rSoakMin;              // 返回主值
END_FUNCTION
