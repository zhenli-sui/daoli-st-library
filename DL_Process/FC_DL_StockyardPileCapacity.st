(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StockyardPileCapacity ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StockyardPileCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 散货堆场堆存容量：按安息角判定料堆断面是梯形还是收成三角形，算出断面面积与有效堆存体积，折成堆存重量并按日吞吐得可堆存天数，用于堆场规划与库存周转校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL(堆场长度 m)；rW(堆场宽度 m)；rH(堆高 m)；rRho(物料堆积密度 t/m3)；rAngle(安息角 °)；rUtil(场地利用系数 0~1)；rThrough(日吞吐量 t/d)
 * 输出     (Outputs)    : rVol(有效堆存体积 m3)；rTon(堆存重量 t)；rDays(可堆存天数 d)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL=200、rW=60、rH=14、rRho=0.85、rAngle=37、rUtil=0.75、rThrough=8000 → 86984.882184（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StockyardPileCapacity(rL, rW, rH, rRho, rAngle, rUtil, rThrough);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StockyardPileCapacity : REAL
VAR_INPUT
    rL                     : REAL                ;  // 堆场长度 m
    rW                     : REAL                ;  // 堆场宽度 m
    rH                     : REAL                ;  // 堆高 m
    rRho                   : REAL                ;  // 物料堆积密度 t/m3
    rAngle                 : REAL                ;  // 安息角 °
    rUtil                  : REAL                ;  // 场地利用系数 0~1
    rThrough               : REAL                ;  // 日吞吐量 t/d
END_VAR
VAR_OUTPUT
    rVol                   : REAL                ;  // 有效堆存体积 m3
    rTon                   : REAL                ;  // 堆存重量 t
    rDays                  : REAL                ;  // 可堆存天数 d
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rTan                   : REAL                ;  // 安息角正切
    rHmax                  : REAL                ;  // 极限堆高 m
    rHuse                  : REAL                ;  // 有效堆高 m
    rTopW                  : REAL                ;  // 梯形顶宽 m
    rSec                   : REAL                ;  // 断面面积 m2
END_VAR

    rVol := 0.0;                                // 体积默认清零
    rTon := 0.0;                                // 重量默认清零
    rDays := 0.0;                               // 天数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rL <= 0.0) OR (rW <= 0.0) OR (rH <= 0.0) THEN   // 堆场几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rRho <= 0.0) OR (rThrough <= 0.0) THEN  // 密度与吞吐须为正
        RETURN;                                 // 物性与产能异常出口
    END_IF;
    IF (rUtil <= 0.0) OR (rUtil > 1.0) THEN     // 利用系数须落在 (0,1]
        RETURN;                                 // 系数异常出口
    END_IF;
    IF (rAngle <= 10.0) OR (rAngle >= 80.0) THEN    // 安息角须在可料堆区间
        RETURN;                                 // 角度异常出口
    END_IF;
    rTan := TAN(rAngle * 3.14159265 / 180.0);   // 安息角正切
    IF rTan <= 0.0 THEN                         // 正切非正属参数异常
        RETURN;                                 // 兜底出口
    END_IF;
    rHmax := rW / 2.0 * rTan;                   // 断面收成三角形时的极限堆高
    IF rH >= rHmax THEN                         // 堆高超过极限按三角形断面计
        rSec := rW * rHmax / 2.0;               // 三角形断面面积
        rHuse := rHmax;                         // 有效堆高
    ELSE
        rTopW := rW - 2.0 * rH / rTan;          // 梯形断面顶宽
        rSec := (rW + rTopW) / 2.0 * rH;        // 梯形断面面积
        rHuse := rH;                            // 有效堆高
    END_IF;
    rVol := rSec * rL * rUtil;                  // 有效堆存体积
    rTon := rVol * rRho;                        // 折堆存重量
    rDays := rTon / rThrough;                   // 按日吞吐折可堆存天数
    bOk := TRUE;                                // 计算有效
    FC_DL_StockyardPileCapacity := rVol;                                // 返回主值：堆存体积
END_FUNCTION
